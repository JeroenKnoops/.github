#import "lib.typ": *

#let width = 460pt
#let height = 430pt
#let left = 36pt
#let right-margin = 64pt
#let top = 58pt
#let cumulative-height = 240pt
#let daily-gap = 30pt
#let daily-height = 60pt
#let plot-width = width - left - right-margin
#let cumulative-baseline = top + cumulative-height
#let daily-top = cumulative-baseline + daily-gap
#let daily-baseline = daily-top + daily-height
#set page(width: width, height: height, margin: 0pt, fill: bg)
#set text(font: chart-font, size: 9pt, fill: ink)

#let series = data.at("series")
#let first = series.first()
#let last = series.last()
#let ticks = data.at("ticks")
#let max-daily = max-field(series, "daily_commits")
#let xs = series.map(day => day.at("x"))
#let cumulative-ys = series.map(day => day.at("y"))
#let daily-ys = series.map(day => day.at("daily_commits"))

#let px(p) = left + p.at("x") * plot-width
#let py(p) = top + (1 - p.at("y")) * cumulative-height
#let dpy(p) = daily-top + (1 - p.at("daily_commits") / max-daily) * daily-height

#place(dx: left, dy: top)[
  #lq.diagram(
    width: plot-width,
    height: cumulative-height,
    xlim: (0, 1),
    ylim: (0, 1),
    xaxis: none,
    yaxis: none,
    grid: none,
    margin: 0%,
    legend: none,
    fill: none,
    lq.plot(
      xs,
      cumulative-ys,
      stroke: line-stroke,
      mark: none,
    ),
  )
]

#if max-daily > 0 {
  place(dx: left, dy: daily-top)[
    #lq.diagram(
      width: plot-width,
      height: daily-height,
      xlim: (0, 1),
      ylim: (0, max-daily),
      xaxis: none,
      yaxis: none,
      grid: none,
      margin: 0%,
      legend: none,
      fill: none,
      lq.stem(
        xs,
        daily-ys,
        base: 0,
        base-stroke: none,
        stroke: needle-stroke,
        mark: none,
      ),
    )
  ]
}

#for tick in ticks {
  let x = px(tick)
  abs-line((x, daily-baseline + 1pt), (x, daily-baseline - 2.5pt), tick-stroke)
  place(dx: x - 18pt, dy: daily-baseline + 8pt)[
    #text(size: 8pt, fill: muted)[#tick.at("label")]
  ]
}

#place(dx: left, dy: 10pt)[
  #text(size: 13pt, weight: "semibold", fill: ink)[Commits since org creation]
]

#place(dx: px(last) + 5pt, dy: py(last) - 10pt)[
  #text(size: 11pt, weight: "semibold", fill: ink)[#fmt(data.at("total_commits")) total]
]

#if max-daily > 0 {
  place(dx: px(last) + 5pt, dy: dpy(last) - 7pt)[
    #text(size: 8pt, fill: muted)[#fmt(last.at("daily_commits")) on #short-date(last.at("day"))]
  ]
}

#image-border(width, height)
