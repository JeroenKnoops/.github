#import "lib.typ": *

#let height = 218pt
#let width = 430pt
#set page(width: width, height: height, margin: 0pt, fill: bg)
#set text(font: chart-font, size: 9pt, fill: ink)

#let languages = data.at("languages")

#header(
  [Language mix],
  metric: languages.len(),
  metric-label: [languages],
  card-width: width,
)

#label(36pt, 54pt, [language], size: 7.2pt, fill: muted)
#label(174pt, 54pt, [repos], size: 7.2pt, fill: muted, width: 32pt, align-pos: right)
#label(266pt, 54pt, [commits], size: 7.2pt, fill: muted, width: 44pt, align-pos: right)
#label(364pt, 54pt, [stars], size: 7.2pt, fill: muted, width: 36pt, align-pos: right)

#for i in range(languages.len()) {
  let lang = languages.at(i)
  let y = 80pt + i * 22pt
  label(36pt, y, lang.at("name"), size: 9pt, weight: "semibold")
  label(174pt, y, str(lang.at("repo_count")), size: 8pt, width: 32pt, align-pos: right)
  label(266pt, y, fmt(lang.at("commits")), size: 8pt, width: 44pt, align-pos: right)
  label(364pt, y, fmt(lang.at("stars")), size: 8pt, width: 36pt, align-pos: right)
}

#image-border(width, height)
