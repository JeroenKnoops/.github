#import "lib.typ": *

#let height = 286pt
#let width = 700pt
#set page(width: width, height: height, margin: 0pt, fill: bg)
#set text(font: chart-font, size: 9pt, fill: ink)

#let themes = data.at("themes")
#let max-repos = max-field(themes, "repo_count")
#let max-commits = max-field(themes, "commits")
#let max-stars = max-field(themes, "stars")
#let bar-width = 56pt

#header(
  [Project themes],
  metric: data.at("repo_count"),
  metric-label: [repos],
  card-width: width,
)

#label(36pt, 54pt, [theme], size: 7.2pt, fill: muted)
#label(174pt, 54pt, [repos], size: 7.2pt, fill: muted, width: 32pt, align-pos: right)
#label(286pt, 54pt, [commits], size: 7.2pt, fill: muted, width: 44pt, align-pos: right)
#label(434pt, 54pt, [stars], size: 7.2pt, fill: muted, width: 44pt, align-pos: right)
#label(560pt, 54pt, [projects], size: 7.2pt, fill: muted)

#for i in range(themes.len()) {
  let theme = themes.at(i)
  let y = 84pt + i * 32pt
  let names = theme.at("repos").slice(0, calc.min(5, theme.at("repos").len())).join(", ")
  label(36pt, y, theme.at("name"), size: 9pt, weight: "semibold")
  label(174pt, y, str(theme.at("repo_count")), size: 8pt, width: 32pt, align-pos: right)
  hbar(216pt, y + 5pt, bar-width, theme.at("repo_count"), max-repos, fill: accent)
  label(286pt, y, fmt(theme.at("commits")), size: 8pt, width: 44pt, align-pos: right)
  hbar(340pt, y + 5pt, bar-width, theme.at("commits"), max-commits, fill: accent)
  label(434pt, y, fmt(theme.at("stars")), size: 8pt, width: 44pt, align-pos: right)
  hbar(488pt, y + 5pt, bar-width, theme.at("stars"), max-stars, fill: accent)
  label(560pt, y, names, size: 7.2pt, fill: quiet, width: 118pt)
}

#image-border(width, height)
