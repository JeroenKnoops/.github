#import "lib.typ": *

#let height = 338pt
#let width = 640pt
#set page(width: width, height: height, margin: 0pt, fill: bg)
#set text(font: chart-font, size: 9pt, fill: ink)

#let repos = data.at("key_projects")
#let max-stars = max-field(repos, "stars")
#let max-commits = max-field(repos, "commits")

#header(
  [Key projects],
  metric: data.at("star_count"),
  metric-label: [stars],
  card-width: width,
)

#label(36pt, 54pt, [project], size: 7.2pt, fill: muted)
#label(338pt, 54pt, [stars], size: 7.2pt, fill: muted, width: 38pt, align-pos: right)
#label(450pt, 54pt, [commits], size: 7.2pt, fill: muted, width: 38pt, align-pos: right)
#label(584pt, 54pt, [pushed], size: 7.2pt, fill: muted, width: 42pt, align-pos: right)

#for i in range(repos.len()) {
  let repo = repos.at(i)
  let y = 82pt + i * 30pt
  label(36pt, y, repo.at("name"), size: 9pt, weight: "semibold")
  label(104pt, y + 1pt, repo.at("summary"), size: 7.1pt, fill: muted, width: 206pt)
  label(338pt, y, fmt(repo.at("stars")), size: 8pt, width: 38pt, align-pos: right)
  hbar(386pt, y + 5pt, 48pt, repo.at("stars"), max-stars, fill: accent)
  label(450pt, y, fmt(repo.at("commits")), size: 8pt, width: 38pt, align-pos: right)
  hbar(498pt, y + 5pt, 48pt, repo.at("commits"), max-commits, fill: accent)
  label(584pt, y, short-date(repo.at("pushed_at")), size: 7.4pt, fill: muted, width: 42pt, align-pos: right)
}

#image-border(width, height)
