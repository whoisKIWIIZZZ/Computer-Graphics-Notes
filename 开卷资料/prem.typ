// 字体设置：Fandol（中文）+ TeX Gyre Pagella / Heros（西文）+ TeX Gyre Pagella Math（数学）
// 用法：文档开头 #import "prem.typ": *，随后 #show: conf
// 编译：typst compile main.typ

#let latin = "TeX Gyre Pagella"
#let cjk = "FandolSong"

// 无衬线：西文 Heros，中文黑体
#let heiti(body) = text(font: ("TeX Gyre Heros", "FandolHei"), body)
// 楷体：中文用 FandolKai，西文保持 Pagella
#let kaishu(body) = text(font: (latin, "FandolKai"), body)
// 仿宋
#let fangsong(body) = text(font: (latin, "FandolFang R"), body)
// 等宽：按 x 高度与正文对齐（431/469）
#let mono(body) = box(text(font: "Latin Modern Mono", size: 1.088em, body))

// 左图右文：图占 width 指定的栏宽，正文在右栏顶部对齐
#let image-text(img, body, width: 46%, gutter: 1.4em) = grid(
  columns: (width, 1fr),
  gutter: gutter,
  align: (center, left),
  img,
  body,
)

// 标题页：对应 \maketitle，标题 \LARGE 加粗，作者与日期 \normalsize
#let cover(title: [], subtitle: none, author: none, date: none) = align(center)[
  #set par(spacing: 0pt)
  #v(4.2em)
  #text(size: 17.28pt, weight: "bold")[#title]
  #if subtitle != none [
    #v(16.7pt)
    #text(size: 17.28pt, weight: "bold")[#subtitle]
  ]
  #if author != none [
    #v(24.8pt)
    #text(size: 11pt)[#author]
  ]
  #if date != none [
    #v(if author != none { 9pt } else { 24.8pt })
    #text(size: 11pt)[#date]
  ]
]

// 摘要：左右各缩进 2.5em，10pt，标题居中加粗
#let abstract-block(body) = block(
  inset: (left: 2.5em, right: 2.5em),
  above: 3.18em,
  below: 1.2em,
)[
  #align(center)[#text(size: 10pt, weight: "bold")[摘要]]
  #v(5.5pt)
  #block[
    #set text(size: 10pt)
    #set par(leading: 0.76em, spacing: 0.76em)
    #body
  ]
]

#let conf(body) = {
  set page(paper: "a4", margin: 2.5cm, numbering: "1", number-align: center)
  set text(font: (latin, cjk), size: 11pt, lang: "zh", region: "cn")
  // 行距 0.8em 对应 ctex 的 1.3 倍行距；段间距取一行，与 \parskip=0 的排版一致
  set par(
    justify: true,
    leading: 0.8em,
    spacing: 0.8em,
    first-line-indent: (amount: 2em, all: true),
  )
  set list(indent: 2em, spacing: 0.55em)
  set enum(indent: 2em, spacing: 0.55em)

  // 节标题：\Large / \large / \normalsize 加粗，编号与标题间空 1em
  set heading(numbering: "1.1")
  show heading: it => {
    let (size, above, below) = if it.level == 1 {
      (14.4pt, 1.83em, 1.25em)
    } else if it.level == 2 {
      (12pt, 1.3em, 1.23em)
    } else {
      (11pt, 1.1em, 0.55em)
    }
    let num = if it.numbering != none {
      numbering(it.numbering, ..counter(heading).at(it.location())) + h(1em)
    }
    block(above: above, below: below, sticky: true)[
      #set par(first-line-indent: 0pt)
      #text(font: (latin, cjk), size: size, weight: "bold")[#num#it.body]
    ]
  }

  show math.equation: set text(font: "TeX Gyre Pagella Math")
  show math.equation.where(block: true): set block(above: 10pt, below: 10pt)

  // 默认行为：表格、图及其题注居中
  show table: it => align(center, it)
  show figure: set align(center)
  show figure.caption: it => align(center, it)
  show image: it => align(center, it)

  // 强调：中文用楷体，西文用 Pagella 斜体
  show emph: it => text(font: (latin, "FandolKai"), style: "italic", it.body)

  body
}
