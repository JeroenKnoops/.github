#!/usr/bin/env nu

def date_label [day: string] {
  let names = [Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec]
  let parts = ($day | split row "-")
  let name = ($names | get (($parts.1 | into int) - 1))
  let day_num = ($parts.2 | into int)
  $"($name) ($day_num), ($parts.0)"
}

def month_day_label [day: string] {
  let names = [Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec]
  let parts = ($day | split row "-")
  let name = ($names | get (($parts.1 | into int) - 1))
  let day_num = ($parts.2 | into int)
  $"($name) ($day_num)"
}

def month_day_slug [day: string] {
  let names = [jan feb mar apr may jun jul aug sep oct nov dec]
  let parts = ($day | split row "-")
  let name = ($names | get (($parts.1 | into int) - 1))
  let day_num = ($parts.2 | into int)
  $"($name)_($day_num)"
}

def badge_line [title: string, label: string, value: string, color: string, logo: string, target: string] {
  let image = $"https://img.shields.io/badge/($label)-($value)-($color)?style=flat-square&logo=($logo)"
  ["[![" $title "](" $image ")](" $target ")"] | str join ""
}

def sync_readme [data: record] {
  let readme = "README.md"

  if not ($readme | path exists) {
    print $"skipped ($readme); file not found"
    return
  }

  let org = $data.org
  let repo_url = $"https://github.com/orgs/($org)/repositories"
  let commits_label = $"commits_since_(month_day_slug $data.start_date)"
  let commits_title = $"Default branch commits since (month_day_label $data.start_date)"
  let updated = (
    open --raw $readme
    | lines
    | each {|line|
        if ($line | str starts-with "[![Public repositories]") {
          badge_line "Public repositories" "public_repos" ($data.repo_count | into string) "2ea44f" "github" $repo_url
        } else if ($line | str starts-with "[![Stars]") {
          badge_line "Stars" "stars" ($data.star_count | into string) "f1e05a" "github" $"($repo_url)?q=&type=source&language=&sort=stargazers"
        } else if ($line | str starts-with "[![Forks]") {
          badge_line "Forks" "forks" ($data.fork_count | into string) "8b949e" "github" $repo_url
        } else if ($line | str starts-with "[![Default branch commits") {
          badge_line $commits_title $commits_label ($data.total_commits | into string) "0969da" "git" $repo_url
        } else {
          $line
        }
      }
    | str join (char newline)
  )

  $"($updated)(char newline)" | save --force $readme
  print $"synced aggregate badges in ($readme)"
}

def is_cache_fresh [data_path: string] {
  if not ($data_path | path exists) {
    return false
  }

  let modified = (ls $data_path | get modified | first)
  ((date now) - $modified) < 1hr
}

def render_cards [data_path: string, out_dir: string] {
  let cards = [
    {src: "charts/commit-history.typ", out: "commit-history.svg"},
    {src: "charts/key-projects.typ", out: "key-projects.svg"},
    {src: "charts/people.typ", out: "people.svg"},
    {src: "charts/language-mix.typ", out: "language-mix.svg"},
    {src: "charts/project-themes.typ", out: "project-themes.svg"},
  ]

  for theme in [light dark] {
    let theme_dir = ($out_dir | path join $theme)
    mkdir $theme_dir

    for card in $cards {
      let out = ($theme_dir | path join $card.out)
      ^typst compile $card.src $out --root . --input $"data=/($data_path)" --input $"theme=($theme)"
      print $"rendered ($out)"
    }
  }
}

def repo_theme [name: string] {
  if $name in [dix rom nixtopsy npr] {
    "Nix inspection"
  } else if $name in [circus ncro nixos-core custos typst-flake] {
    "Nix systems"
  } else if $name in [cade ides tack workflows] {
    "Dev environments"
  } else if $name in [inshellah xdg-utils.nu autonym headroom pound] {
    "Shell and desktop"
  } else {
    "Org and web"
  }
}

def purpose [name: string, description: string] {
  if ($description | str length) > 0 {
    $description
  } else if $name == "autonym" {
    "Nushell project automation and naming utilities"
  } else if $name == "sisyphean-logo" {
    "Logo and design assets"
  } else {
    "Maintained organization project"
  }
}

def shorten [value: string, max: int] {
  if ($value | str length) <= $max {
    $value
  } else {
    ($value | str substring 0..($max - 2)) + "..."
  }
}

def fetch_commits [org: string, repo: string, start_date: string] {
  let since = $"($start_date)T00:00:00Z"
  let query = '
    query($owner: String!, $name: String!, $cursor: String, $since: GitTimestamp!) {
      repository(owner: $owner, name: $name) {
        defaultBranchRef {
          target {
            ... on Commit {
              history(first: 100, after: $cursor, since: $since) {
                pageInfo { hasNextPage endCursor }
                nodes {
                  committedDate
                  author {
                    name
                    email
                    user {
                      login
                      url
                    }
                  }
                }
              }
            }
          }
        }
      }
    }
  '

  mut cursor = null
  mut commits = []

  loop {
    let page = if $cursor == null {
      ^gh api graphql -f $"owner=($org)" -f $"name=($repo)" -f $"since=($since)" -f $"query=($query)" | from json
    } else {
      ^gh api graphql -f $"owner=($org)" -f $"name=($repo)" -f $"since=($since)" -f $"cursor=($cursor)" -f $"query=($query)" | from json
    }

    let history = $page.data.repository.defaultBranchRef.target.history
    let rows = (
      $history.nodes
      | each {|commit|
          let login = ($commit.author.user.login? | default "")
          let name = ($commit.author.name? | default "")
          let email = ($commit.author.email? | default "")
          {
            repo: $repo,
            day: ($commit.committedDate | str substring 0..9),
            author_key: (if ($login | is-not-empty) { $login } else if ($email | is-not-empty) { $email } else { $name }),
            author_login: $login,
            author_name: (if ($name | is-not-empty) { $name } else if ($login | is-not-empty) { $login } else { $email }),
          }
        }
    )
    $commits = ($commits | append $rows)

    if not $history.pageInfo.hasNextPage {
      break
    }

    $cursor = $history.pageInfo.endCursor
  }

  $commits
}

def daily_series [commits: list, start_date: string, end_date: string] {
  let day_counts = (
    $commits
    | get day
    | group-by
    | transpose day commits
    | each {|row| {day: $row.day, count: ($row.commits | length)}}
    | sort-by day
  )

  mut current = ($start_date | into datetime)
  mut day_range = []
  loop {
    let day = ($current | format date "%Y-%m-%d")
    $day_range = ($day_range | append $day)
    if $day == $end_date {
      break
    }
    $current = ($current + 1day)
  }

  let total_commits = ($commits | length)
  let day_total = ($day_range | length)
  mut cumulative = 0
  mut series = []

  for item in ($day_range | enumerate) {
    let day = $item.item
    let count = (
      $day_counts
      | where day == $day
      | get count?
      | first
      | default 0
    )
    $cumulative = $cumulative + $count
    let x = if $day_total > 1 { $item.index / ($day_total - 1) } else { 0 }
    let y = if $total_commits > 0 { $cumulative / $total_commits } else { 0 }

    $series = ($series | append {
      day: $day,
      label: (date_label $day),
      commits: $cumulative,
      daily_commits: $count,
      x: $x,
      y: $y,
    })
  }

  $series
}

def main [] {
  let org = ($env.ORG? | default "manic-systems")
  let start_date = ($env.ORG_START_DATE? | default "2026-05-20")
  let data_path = ($env.ORG_CARDS_DATA? | default "assets/commit-history.json")
  let out_dir = ($env.ORG_CARDS_OUT_DIR? | default "assets")
  let updated_at = (date now | date to-timezone UTC | format date "%Y-%m-%d")

  if (is_cache_fresh $data_path) {
    let data = (open $data_path)
    sync_readme $data
    render_cards $data_path $out_dir
    print $"used cached ($data_path) with ($data.total_commits) commits since ($data.start_date)"
    return
  }

  let repos_raw = (
    ^gh repo list $org
      --limit 100
      --visibility=public
      --source
      --json name,description,isArchived,isFork,stargazerCount,forkCount,pushedAt,updatedAt,primaryLanguage,url,repositoryTopics,defaultBranchRef
    | from json
    | where isArchived == false
    | where isFork == false
    | where {|repo| (($repo.defaultBranchRef.name? | default "") | is-not-empty) }
  )

  mut commits = []
  for repo in $repos_raw {
    print $"fetching ($repo.name)"
    $commits = ($commits | append (fetch_commits $org $repo.name $start_date))
  }

  if ($commits | is-empty) {
    error make {msg: $"no commits found for ($org) since ($start_date)"}
  }

  let repo_commit_counts = (
    $commits
    | group-by repo
    | transpose name rows
    | each {|row| {name: $row.name, commits: ($row.rows | length)}}
  )

  let repos = (
    $repos_raw
    | each {|repo|
        let commit_count = (
          $repo_commit_counts
          | where name == $repo.name
          | get commits?
          | first
          | default 0
        )
        {
          name: $repo.name,
          description: (purpose $repo.name ($repo.description? | default "")),
          summary: (shorten (purpose $repo.name ($repo.description? | default "")) 62),
          url: $repo.url,
          language: ($repo.primaryLanguage.name? | default "Other"),
          stars: $repo.stargazerCount,
          forks: $repo.forkCount,
          commits: $commit_count,
          score: (($repo.stargazerCount * 2) + ($repo.forkCount * 10) + $commit_count),
          pushed_at: ($repo.pushedAt | str substring 0..9),
          default_branch: $repo.defaultBranchRef.name,
          theme: (repo_theme $repo.name),
          topics: (($repo.repositoryTopics? | default []) | get name? | default []),
        }
      }
    | sort-by --reverse score stars commits
  )

  let series = (daily_series $commits $start_date $updated_at)
  let ticks = (
    if ($series | length) <= 1 {
      [$series.0]
    } else {
      [0, ((($series | length) - 1) / 2 | math floor), (($series | length) - 1)]
      | uniq
      | each {|idx| $series | get $idx}
    }
  )

  let contributors = (
    $commits
    | where {|commit|
        let key = ($commit.author_key | str downcase)
        ($key | is-not-empty) and not ($key | str ends-with "[bot]")
      }
    | group-by author_key
    | transpose key rows
    | each {|row|
        let first = ($row.rows | first)
        let repos_touched = ($row.rows | get repo | uniq | sort)
        {
          key: $row.key,
          login: $first.author_login,
          name: $first.author_name,
          commits: ($row.rows | length),
          repo_count: ($repos_touched | length),
          repos: $repos_touched,
        }
      }
    | sort-by --reverse commits repo_count
  )

  let languages = (
    $repos
    | group-by language
    | transpose name rows
    | each {|row|
        {
          name: $row.name,
          repo_count: ($row.rows | length),
          commits: ($row.rows | get commits | math sum),
          stars: ($row.rows | get stars | math sum),
        }
      }
    | sort-by --reverse repo_count commits stars
  )

  let themes = (
    $repos
    | group-by theme
    | transpose name rows
    | each {|row|
        {
          name: $row.name,
          repo_count: ($row.rows | length),
          commits: ($row.rows | get commits | math sum),
          stars: ($row.rows | get stars | math sum),
          repos: ($row.rows | sort-by --reverse stars commits | get name),
        }
      }
    | sort-by --reverse commits stars
  )

  let data = {
    org: $org,
    start_date: $start_date,
    updated_at: $updated_at,
    repo_count: ($repos | length),
    star_count: ($repos | get stars | math sum),
    fork_count: ($repos | get forks | math sum),
    total_commits: ($commits | length),
    series: $series,
    ticks: $ticks,
    repos: $repos,
    key_projects: ($repos | first 8),
    contributors: $contributors,
    languages: $languages,
    themes: $themes,
  }

  mkdir ($data_path | path dirname)
  mkdir $out_dir
  $data | to json --indent 2 | save --force $data_path
  sync_readme $data
  render_cards $data_path $out_dir

  print $"wrote ($data_path) with ($commits | length) commits since ($start_date)"
}
