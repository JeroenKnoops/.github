"""Render responsive organization-activity dashboards as high-DPI PNGs."""

from __future__ import annotations

from dataclasses import dataclass
from datetime import date
from pathlib import Path
from typing import Any

import matplotlib as mpl
import matplotlib.pyplot as plt
from matplotlib.axes import Axes
from matplotlib.figure import Figure
from matplotlib.lines import Line2D
from matplotlib.patches import Patch
from matplotlib.ticker import MaxNLocator

plt.switch_backend("agg")
mpl.rcParams.update(
    {
        "font.family": "Liberation Sans",
        "font.size": 9,
        "font.weight": "regular",
    }
)


@dataclass(frozen=True)
class Theme:
    background: str
    ink: str
    muted: str
    grid: str
    opened: str
    closed: str


THEMES = {
    "light": Theme(
        background="#ffffff",
        ink="#111111",
        muted="#5f6368",
        grid="#dedede",
        opened="#f8f8f8",
        closed="#929292",
    ),
    "dark": Theme(
        background="#0d1117",
        ink="#f0f3f6",
        muted="#a5abb3",
        grid="#30363d",
        opened="#151b23",
        closed="#747b84",
    ),
}


def week_label(value: str) -> str:
    parsed = date.fromisoformat(value)
    return f"{parsed.strftime('%b')} {parsed.day}"


class Dashboard:
    def __init__(self, width: float, height: float, theme: Theme) -> None:
        self.width = width
        self.height = height
        self.theme = theme
        self.figure: Figure = plt.figure(
            figsize=(width / 72, height / 72),
            dpi=72,
            facecolor=theme.background,
        )
        self.figure.patch.set_edgecolor(theme.ink)
        self.figure.patch.set_linewidth(0.9)
        self.canvas: Axes = self.figure.add_axes((0, 0, 1, 1))
        self.canvas.set(xlim=(0, width), ylim=(height, 0))
        self.canvas.axis("off")

    def text(
        self,
        x: float,
        y: float,
        value: object,
        *,
        size: float,
        color: str | None = None,
        weight: str = "regular",
        align: str = "left",
    ) -> None:
        self.canvas.text(
            x,
            y,
            str(value),
            fontsize=size,
            color=color or self.theme.ink,
            fontweight=weight,
            ha=align,
            va="top",
        )

    def line(
        self, x1: float, y1: float, x2: float, y2: float, *, color: str, width: float
    ) -> None:
        self.canvas.plot(
            (x1, x2), (y1, y2), color=color, linewidth=width, solid_capstyle="butt"
        )

    def chart_axes(
        self, left: float, top: float, right: float, bottom: float
    ) -> tuple[Axes, Axes]:
        axes = self.figure.add_axes(
            (
                left / self.width,
                bottom / self.height,
                (self.width - left - right) / self.width,
                (self.height - top - bottom) / self.height,
            )
        )
        issues_axes = axes.twinx()
        return axes, issues_axes

    def save(self, output: Path) -> None:
        output.parent.mkdir(parents=True, exist_ok=True)
        self.figure.savefig(
            output,
            format="png",
            dpi=144,
            facecolor=self.theme.background,
            edgecolor=self.theme.ink,
        )
        plt.close(self.figure)


def metric(
    dashboard: Dashboard,
    x: float,
    y: float,
    value: str,
    label: str,
    *,
    value_size: float,
    label_size: float,
    align: str = "left",
) -> None:
    dashboard.text(x, y, value, size=value_size, weight="bold", align=align)
    dashboard.text(
        x,
        y + value_size + 7,
        label,
        size=label_size,
        color=dashboard.theme.muted,
        align=align,
    )


def legend(
    dashboard: Dashboard,
    *,
    mobile: bool,
) -> None:
    theme = dashboard.theme
    handles = [
        Line2D([], [], color=theme.ink, linewidth=1.7),
        Patch(facecolor=theme.opened, edgecolor=theme.ink, linewidth=0.8),
        Patch(facecolor=theme.closed, edgecolor=theme.ink, linewidth=0.8),
    ]
    dashboard.figure.legend(
        handles,
        ["Commits", "Issues opened", "Issues closed"],
        loc="upper center" if mobile else "upper left",
        bbox_to_anchor=(0.5, 0.784) if mobile else (28 / 1024, 1 - 188 / 340),
        ncols=3 if mobile else 1,
        frameon=False,
        fontsize=8 if mobile else 9,
        labelcolor=theme.ink,
        handlelength=2.2,
        handletextpad=0.6,
        columnspacing=1.8,
        borderaxespad=0,
    )


def style_chart_axes(
    axes: Axes,
    issues_axes: Axes,
    theme: Theme,
    weekly: list[dict[str, Any]],
    *,
    mobile: bool,
) -> None:
    positions = list(range(len(weekly)))
    commits = [row["commits"] for row in weekly]
    opened = [row["issues_opened"] for row in weekly]
    closed = [row["issues_closed"] for row in weekly]

    axes.set_xlim(-0.55, len(weekly) - 0.45)

    bar_width = 0.28
    issues_axes.bar(
        [position - bar_width / 2 for position in positions],
        opened,
        width=bar_width,
        color=theme.opened,
        edgecolor=theme.ink,
        linewidth=0.65,
        zorder=2,
    )
    issues_axes.bar(
        [position + bar_width / 2 for position in positions],
        closed,
        width=bar_width,
        color=theme.closed,
        edgecolor=theme.ink,
        linewidth=0.65,
        zorder=2,
    )
    axes.plot(positions, commits, visible=False)
    issues_axes.add_artist(
        Line2D(
            positions,
            commits,
            transform=axes.transData,
            color=theme.ink,
            linewidth=1.7,
            solid_capstyle="round",
            solid_joinstyle="round",
            zorder=4,
        )
    )

    axes.set_ylim(bottom=0)
    issues_axes.set_ylim(bottom=0)
    axes.yaxis.set_major_locator(MaxNLocator(nbins=4, integer=True))
    issues_axes.yaxis.set_major_locator(MaxNLocator(nbins=4, integer=True))
    axes.set_ylabel("Commits", color=theme.ink, fontsize=9 if mobile else 10)
    issues_axes.set_ylabel("Issues", color=theme.ink, fontsize=9 if mobile else 10)

    if mobile:
        label_positions = [position for position in positions if position % 2 == 0]
    else:
        label_positions = positions
    axes.set_xticks(label_positions)
    axes.set_xticklabels(
        [week_label(weekly[position]["week_start"]) for position in label_positions],
        fontsize=7.2 if mobile else 8,
        color=theme.muted,
    )

    tick_size = 7.5 if mobile else 8
    axes.tick_params(
        axis="y", colors=theme.muted, labelsize=tick_size, width=0.7, length=3
    )
    issues_axes.tick_params(
        axis="y", colors=theme.muted, labelsize=tick_size, width=0.7, length=3
    )
    axes.tick_params(axis="x", colors=theme.muted, width=0, length=0, pad=8)
    axes.yaxis.grid(True, color=theme.grid, linewidth=0.55, alpha=0.8)
    axes.set_axisbelow(True)

    axes.spines["top"].set_visible(False)
    axes.spines["right"].set_visible(False)
    issues_axes.spines["top"].set_visible(False)
    issues_axes.spines["left"].set_visible(False)
    for spine in (
        axes.spines["left"],
        axes.spines["bottom"],
        issues_axes.spines["right"],
    ):
        spine.set_color(theme.ink)
        spine.set_linewidth(0.75)
    axes.patch.set_alpha(0)
    issues_axes.patch.set_alpha(0)


def render_desktop(data: dict[str, Any], theme: Theme, output: Path) -> None:
    dashboard = Dashboard(1024, 340, theme)
    metric(
        dashboard,
        28,
        34,
        f"{data['total_commits']:,}",
        "commits",
        value_size=28,
        label_size=12,
    )
    dashboard.line(28, 94, 232, 94, color=theme.grid, width=0.7)
    metric(
        dashboard,
        28,
        111,
        f"{data['open_issues']:,}",
        "open issues",
        value_size=21,
        label_size=12,
    )
    dashboard.line(28, 166, 232, 166, color=theme.grid, width=0.7)
    legend(dashboard, mobile=False)

    axes, issues_axes = dashboard.chart_axes(left=310, top=36, right=65, bottom=54)
    style_chart_axes(axes, issues_axes, theme, data["weekly"], mobile=False)
    dashboard.save(output)


def render_mobile(data: dict[str, Any], theme: Theme, output: Path) -> None:
    dashboard = Dashboard(400, 500, theme)
    metric(
        dashboard,
        24,
        26,
        f"{data['total_commits']:,}",
        "commits",
        value_size=21,
        label_size=8.5,
    )
    metric(
        dashboard,
        376,
        26,
        f"{data['open_issues']:,}",
        "open issues",
        value_size=21,
        label_size=8.5,
        align="right",
    )
    dashboard.line(24, 87, 376, 87, color=theme.grid, width=0.7)

    legend(dashboard, mobile=True)
    axes, issues_axes = dashboard.chart_axes(left=50, top=150, right=48, bottom=55)
    style_chart_axes(axes, issues_axes, theme, data["weekly"], mobile=True)
    dashboard.save(output)


def render_all(data: dict[str, Any], output_dir: Path) -> None:
    for theme_name, theme in THEMES.items():
        theme_dir = output_dir / theme_name
        desktop = theme_dir / "org-activity.png"
        mobile = theme_dir / "org-activity-mobile.png"
        render_desktop(data, theme, desktop)
        print(f"rendered {desktop}")
        render_mobile(data, theme, mobile)
        print(f"rendered {mobile}")
