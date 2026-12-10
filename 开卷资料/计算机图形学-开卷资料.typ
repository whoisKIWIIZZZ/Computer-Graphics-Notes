#import "prem.typ": *
#show: conf
#set heading(numbering: (..n) => numbering("1.1.1", ..n.pos()))
#set document(title: "计算机图形学 · 开卷资料")
#set page(paper: "a4", margin: 1.5cm, numbering: "1", number-align: center)
#cover(
  title: "计算机图形学开卷资料",
  author: "whoisKIWIIZZZ",
  date: [],
)

#show "）":")"
#show "：":":"
#show "。":"."
#show "（":"("
#show "，":","
#show "；":";"

// 目录：章一级，带页码
#pagebreak()
#columns(2, gutter: 12pt, outline(title: [目录], depth: 3, indent: auto))

// 考点索引：每章一栏，只列最可能考的点
#include "index.typ"

#pagebreak()
#include "c1.typ"

//#pagebreak()



#include "c2.typ"

//#pagebreak()

#include "c3.typ"

//#pagebreak()

#include "c4.typ"

//#pagebreak()

#include "c5.typ"

//#pagebreak()

#include "c6.typ"

//#pagebreak()

#include "c7.typ"

//#pagebreak()

#include "c8.typ"

//#pagebreak()

#include "c9.typ"

//#pagebreak()

#include "c10.typ"

//#pagebreak()

#include "c11.typ"

//#pagebreak()

#include "c12.typ"

//#pagebreak()

#include "c13.typ"

//#pagebreak()

#include "c14.typ"

//#pagebreak()

#include "c15.typ"

//#pagebreak()

#include "c16.typ"

//#pagebreak()

#include "c17.typ"

//#pagebreak()

#include "c18.typ"

//#pagebreak()

#include "c19.typ"

//#pagebreak()

#include "c20.typ"

//#pagebreak()

#include "c21.typ"

//#pagebreak()

#include "c22.typ"

//#pagebreak()

#include "c23.typ"

//#pagebreak()

#include "c24.typ"

#set heading(numbering: "A.1.1")  // 先设置编号模式
#counter(heading).update(0)   // 重置计数器，让下一个标题从 0 开始计数

#include "appendixA-c18.typ"