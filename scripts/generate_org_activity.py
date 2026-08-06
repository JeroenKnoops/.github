"""Collect rolling organization activity and render the README dashboard."""

from __future__ import annotations

import json
import os
from collections import Counter
from collections.abc import Iterable
from datetime import UTC, date, datetime, timedelta
from pathlib import Path
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

from render_org_activity import render_all

GITHUB_GRAPHQL_URL = "https://api.github.com/graphql"
WEEK_COUNT = 12
ORG = "manic-systems"
OUT_DIR = Path("assets")

REPOSITORIES_QUERY = """
query($org: String!, $cursor: String) {
  organization(login: $org) {
    repositories(
      first: 100
      after: $cursor
      privacy: PUBLIC
      isArchived: false
      isFork: false
      orderBy: {field: PUSHED_AT, direction: DESC}
    ) {
      pageInfo { hasNextPage endCursor }
      nodes {
        name
        defaultBranchRef { name }
        openIssues: issues(states: OPEN) { totalCount }
      }
    }
  }
}
"""

COMMITS_QUERY = """
query($owner: String!, $name: String!, $cursor: String, $since: GitTimestamp!) {
  repository(owner: $owner, name: $name) {
    defaultBranchRef {
      target {
        ... on Commit {
          history(first: 100, after: $cursor, since: $since) {
            pageInfo { hasNextPage endCursor }
            nodes { committedDate }
          }
        }
      }
    }
  }
}
"""

ISSUES_QUERY = """
query($owner: String!, $name: String!, $cursor: String, $since: DateTime!) {
  repository(owner: $owner, name: $name) {
    issues(
      first: 100
      after: $cursor
      filterBy: {since: $since}
      orderBy: {field: UPDATED_AT, direction: ASC}
    ) {
      pageInfo { hasNextPage endCursor }
      nodes { createdAt closedAt }
    }
  }
}
"""


class GitHubGraphQL:
    def __init__(self, token: str) -> None:
        if not token:
            raise RuntimeError("GH_TOKEN or GITHUB_TOKEN is required")
        self.token = token

    def execute(self, query: str, variables: dict[str, Any]) -> dict[str, Any]:
        request = Request(
            GITHUB_GRAPHQL_URL,
            data=json.dumps({"query": query, "variables": variables}).encode(),
            headers={
                "Accept": "application/vnd.github+json",
                "Authorization": f"Bearer {self.token}",
                "Content-Type": "application/json",
                "User-Agent": "manic-systems-org-activity",
                "X-GitHub-Api-Version": "2022-11-28",
            },
            method="POST",
        )
        try:
            with urlopen(request, timeout=60) as response:
                payload = json.load(response)
        except HTTPError as error:
            detail = error.read().decode(errors="replace")
            raise RuntimeError(
                f"GitHub GraphQL returned HTTP {error.code}: {detail}"
            ) from error
        except URLError as error:
            raise RuntimeError(
                f"could not reach GitHub GraphQL: {error.reason}"
            ) from error

        if payload.get("errors"):
            messages = "; ".join(
                error.get("message", str(error)) for error in payload["errors"]
            )
            raise RuntimeError(f"GitHub GraphQL failed: {messages}")
        return payload["data"]


def parse_day(value: str) -> date:
    return date.fromisoformat(value[:10])


def activity_window(today: date) -> date:
    return today - timedelta(days=today.weekday(), weeks=WEEK_COUNT - 1)


def fetch_repositories(client: GitHubGraphQL, org: str) -> list[dict[str, Any]]:
    cursor: str | None = None
    repositories: list[dict[str, Any]] = []
    while True:
        data = client.execute(REPOSITORIES_QUERY, {"org": org, "cursor": cursor})
        organization = data.get("organization")
        if organization is None:
            raise RuntimeError(f"GitHub organization not found: {org}")
        page = organization["repositories"]
        repositories.extend(
            repo for repo in page["nodes"] if repo.get("defaultBranchRef")
        )
        if not page["pageInfo"]["hasNextPage"]:
            return repositories
        cursor = page["pageInfo"]["endCursor"]


def fetch_commits(
    client: GitHubGraphQL,
    org: str,
    repo: str,
    window_start: date,
) -> list[date]:
    cursor: str | None = None
    commits: list[date] = []
    since = f"{window_start.isoformat()}T00:00:00Z"
    while True:
        data = client.execute(
            COMMITS_QUERY,
            {"owner": org, "name": repo, "cursor": cursor, "since": since},
        )
        repository = data.get("repository")
        if repository is None or repository.get("defaultBranchRef") is None:
            return commits
        target = repository["defaultBranchRef"].get("target") or {}
        history = target.get("history")
        if history is None:
            return commits
        commits.extend(parse_day(node["committedDate"]) for node in history["nodes"])
        if not history["pageInfo"]["hasNextPage"]:
            return commits
        cursor = history["pageInfo"]["endCursor"]


def fetch_issues(
    client: GitHubGraphQL,
    org: str,
    repo: str,
    window_start: date,
) -> list[dict[str, date | None]]:
    cursor: str | None = None
    issues: list[dict[str, date | None]] = []
    since = f"{window_start.isoformat()}T00:00:00Z"
    while True:
        data = client.execute(
            ISSUES_QUERY,
            {"owner": org, "name": repo, "cursor": cursor, "since": since},
        )
        repository = data.get("repository")
        if repository is None:
            return issues
        page = repository["issues"]
        issues.extend(
            {
                "created": parse_day(node["createdAt"]),
                "closed": parse_day(node["closedAt"]) if node.get("closedAt") else None,
            }
            for node in page["nodes"]
        )
        if not page["pageInfo"]["hasNextPage"]:
            return issues
        cursor = page["pageInfo"]["endCursor"]


def weekly_counts(
    days: Iterable[date], window_start: date, week_count: int
) -> Counter[int]:
    counts: Counter[int] = Counter()
    for day in days:
        index = (day - window_start).days // 7
        if 0 <= index < week_count:
            counts[index] += 1
    return counts


def build_data(
    window_start: date,
    repositories: list[dict[str, Any]],
    commits: list[date],
    issues: list[dict[str, date | None]],
) -> dict[str, Any]:
    commit_counts = weekly_counts(commits, window_start, WEEK_COUNT)
    opened_counts = weekly_counts(
        (issue["created"] for issue in issues if issue["created"] is not None),
        window_start,
        WEEK_COUNT,
    )
    closed_counts = weekly_counts(
        (issue["closed"] for issue in issues if issue["closed"] is not None),
        window_start,
        WEEK_COUNT,
    )

    weekly = []
    for index in range(WEEK_COUNT):
        week_start = window_start + timedelta(weeks=index)
        weekly.append(
            {
                "week_start": week_start.isoformat(),
                "commits": commit_counts[index],
                "issues_opened": opened_counts[index],
                "issues_closed": closed_counts[index],
            }
        )

    return {
        "total_commits": sum(commit_counts.values()),
        "open_issues": sum(repo["openIssues"]["totalCount"] for repo in repositories),
        "weekly": weekly,
    }


def main() -> None:
    today = datetime.now(UTC).date()
    window_start = activity_window(today)
    client = GitHubGraphQL(
        os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN", "")
    )
    repositories = fetch_repositories(client, ORG)
    commits: list[date] = []
    issues: list[dict[str, date | None]] = []
    for repository in repositories:
        name = repository["name"]
        print(f"fetching {name}")
        commits.extend(fetch_commits(client, ORG, name, window_start))
        issues.extend(fetch_issues(client, ORG, name, window_start))

    data = build_data(window_start, repositories, commits, issues)
    render_all(data, OUT_DIR)
    print(f"rendered {data['total_commits']} commits")


if __name__ == "__main__":
    main()
