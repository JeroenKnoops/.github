#import "lib.typ": *

#let height = 330pt
#let width = 640pt
#set page(width: width, height: height, margin: 0pt, fill: bg)
#set text(font: chart-font, size: 9pt, fill: ink)

#let people = data.at("contributors").slice(0, calc.min(8, data.at("contributors").len()))
#let max-commits = max-field(people, "commits")
#let max-repos = max-field(people, "repo_count")

#header(
  [People],
  metric: data.at("contributors").len(),
  metric-label: [people],
  card-width: width,
)

#label(36pt, 54pt, [person], size: 7.2pt, fill: muted)
#label(208pt, 54pt, [commits], size: 7.2pt, fill: muted, width: 38pt, align-pos: right)
#label(340pt, 54pt, [repos touched], size: 7.2pt, fill: muted, width: 74pt, align-pos: right)
#label(470pt, 54pt, [primary footprint], size: 7.2pt, fill: muted)

#for i in range(people.len()) {
  let person = people.at(i)
  let y = 78pt + i * 27pt
  let handle = if person.at("login") == "" { person.at("key") } else { "@" + person.at("login") }
  let repo-list = person.at("repos").slice(0, calc.min(4, person.at("repos").len())).join(", ")
  label(36pt, y, person.at("name"), size: 9pt, weight: "semibold")
  label(36pt, y + 10pt, handle, size: 6.8pt, fill: quiet)
  label(208pt, y, fmt(person.at("commits")), size: 8pt, width: 38pt, align-pos: right)
  hbar(256pt, y + 5pt, 50pt, person.at("commits"), max-commits, fill: accent)
  label(340pt, y, str(person.at("repo_count")), size: 8pt, width: 24pt, align-pos: right)
  hbar(374pt, y + 5pt, 50pt, person.at("repo_count"), max-repos, fill: accent)
  label(470pt, y, repo-list, size: 7.4pt, fill: muted, width: 146pt)
}

#image-border(width, height)
