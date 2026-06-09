#import "@preview/lilaq:0.6.0" as lq

#let data-path = sys.inputs.at("data", default: "/assets/commit-history.json")
#let data = json(data-path)
#let theme = sys.inputs.at("theme", default: "light")
#let dark = theme == "dark"

#let chart-font = "Liberation Sans"
#let bg = if dark { rgb("#0d1117") } else { rgb("#ffffff") }
#let ink = if dark { rgb("#e6edf3") } else { rgb("#24292f") }
#let muted = if dark { rgb("#8b949e") } else { rgb("#57606a") }
#let quiet = if dark { rgb("#6e7681") } else { rgb("#8c959f") }
#let faint = if dark { rgb("#30363d") } else { rgb("#d8dee4") }
#let axis = if dark { rgb("#30363d") } else { rgb("#d0d7de") }
#let accent = if dark { rgb("#b8c3cf") } else { rgb("#536271") }
#let border = if dark { rgb("#3d444d") } else { rgb("#d0d7de") }

#let line-stroke = 1.2pt + accent
#let needle-stroke = 0.85pt + muted
#let tick-stroke = 0.55pt + quiet
#let micro-stroke = 1.05pt

#let fmt(n) = {
  let s = str(n)
  if s.len() <= 3 {
    s
  } else if s.len() <= 6 {
    s.slice(0, s.len() - 3) + "," + s.slice(s.len() - 3)
  } else {
    s
  }
}

#let short-date(date) = {
  let months = ("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
  let parts = date.split("-")
  months.at(int(parts.at(1)) - 1) + " " + parts.at(2)
}

#let abs-line(start, end, stroke) = place(dx: 0pt, dy: 0pt)[
  #line(start: start, end: end, stroke: stroke)
]

#let image-border(width, height) = place(dx: 0.35pt, dy: 0.35pt)[
  #rect(
    width: width - 0.7pt,
    height: height - 0.7pt,
    fill: none,
    stroke: 0.7pt + border,
  )
]

#let label(x, y, body, size: 8pt, fill: ink, weight: "regular", width: auto, align-pos: left) = place(dx: x, dy: y)[
  #if width == auto {
    text(size: size, fill: fill, weight: weight)[#body]
  } else {
    box(width: width)[
      #align(align-pos)[#text(size: size, fill: fill, weight: weight)[#body]]
    ]
  }
]

#let hbar(x, y, width, value, max, fill: accent) = {
  if max > 0 and value > 0 {
    place(dx: x, dy: y - 2pt)[
      #lq.diagram(
        width: width,
        height: 4pt,
        xlim: (0, max),
        ylim: (0, 1),
        xaxis: none,
        yaxis: none,
        grid: none,
        margin: 0%,
        legend: none,
        fill: none,
        lq.hstem(
          (value,),
          (0.5,),
          base: 0,
          base-stroke: none,
          stroke: micro-stroke + fill,
          mark: none,
        ),
      )
    ]
  }
}

#let max-field(rows, field) = {
  let best = 0
  for row in rows {
    if row.at(field) > best {
      best = row.at(field)
    }
  }
  best
}

#let header(title, subtitle: none, metric: none, metric-label: none, card-width: 640pt) = {
  label(36pt, 10pt, title, size: 13pt, weight: "semibold")
  if subtitle != none {
    label(36pt, 28pt, subtitle, size: 8pt, fill: muted)
  }
  if metric != none {
    label(card-width - 136pt, 8pt, fmt(metric), size: 18pt, weight: "semibold", width: 112pt, align-pos: right)
  }
  if metric-label != none {
    label(card-width - 136pt, 31pt, metric-label, size: 8pt, fill: muted, width: 112pt, align-pos: right)
  }
}
