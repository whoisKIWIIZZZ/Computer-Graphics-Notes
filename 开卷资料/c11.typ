#import "@preview/cetz:0.4.2"
#import "prem.typ": image-text
#let et-figure = cetz.canvas(length: 0.55cm, {
  import cetz.draw: *
  set-style(
    stroke: (paint: black, thickness: 0.6pt, join: "round"),
    mark: (scale: 0.85, fill: black, stroke: (paint: black, thickness: 0pt)),
  )
  let A = (1, 1)
  let B = (9, 1)
  let C = (11, 4)
  let D = (9, 7)
  let E = (3, 7)
  let F = (1, 4)

  line(A, B, C, D, E, F, close: true, fill: luma(245), stroke: none)

  for y in range(1, 8) {
    line((0.4, y), (11.6, y), stroke: (paint: luma(225), thickness: 0.25pt))
  }
  for y in (1, 4) {
    line((0.4, y), (11.6, y), stroke: (paint: luma(185), thickness: 0.4pt))
  }

  let excl = (paint: luma(120), thickness: 0.6pt, dash: "dashed")
  line(A, B, stroke: excl)
  line(D, E, stroke: excl)
  content((5, 0.58), text(size: 8pt, fill: luma(80))[水平边，不入表], anchor: "north", frame: "rect", fill: white, stroke: none, padding: 0.02)
  content((6, 7.42), text(size: 8pt, fill: luma(80))[水平边，不入表], anchor: "south", frame: "rect", fill: white, stroke: none, padding: 0.02)

  let et-edge(a, b) = {
    line(a, b)
    mark((a, 50%, b), b, symbol: ">")
  }
  et-edge(A, F)
  et-edge(B, C)
  et-edge(F, E)
  et-edge(C, D)

  for p in (A, B, C, D, E, F) {
    circle(p, radius: 0.055, fill: black, stroke: none)
  }
  let elab(pos, body, anchor) = content(
    pos,
    text(size: 8pt, body),
    anchor: anchor,
    frame: "rect",
    fill: white,
    stroke: none,
    padding: 0.02,
  )
  elab((1.28, 2.5), [FA], "west")
  elab((10.3, 2.35), [BC], "west")
  elab((1.72, 5.72), [EF], "east")
  elab((10.28, 5.72), [CD], "west")
  let vlab(pos, body, anchor) = content(
    pos,
    text(size: 8pt, body),
    anchor: anchor,
    frame: "rect",
    fill: white,
    stroke: none,
    padding: 0.02,
  )
  vlab((1, 0.58), [A(1,1)], "north")
  vlab((9, 0.58), [B(9,1)], "north")
  vlab((11.3, 4), [C(11,4)], "west")
  vlab((9, 7.42), [D(9,7)], "south")
  vlab((3, 7.42), [E(3,7)], "south")
  vlab((0.6, 3.65), [F(1,4)], "north-east")
})

= 区域填充与字符
== 改进的有效边表算法
=== 有效边与有效边表
*有效边*：与当前扫描线相交的边，也称活性边。*有效边表*（Active Edge Table, AET）：把所有有效边按交点 $x$ *递增*串成的链表.
- AET 结点:$n = {x,y_max,1\/k,^star n}$,最后一个表示指向下一条边的指针;
- 边表结点:$n = {x_(y_min),y_max,1\/k,^star n}$,第一个表示在$y_min$位置的x坐标.
- *水平边不入表*：它与扫描线重合，交点不是单点，成对规则会失效 (p4)。
- 每条边只存一次；AET 从桶里取边，$y$ 超过 $y_max$ 即删 (p6)。

=== 顶点处交点计为 1 的处理

扫描线正好穿过顶点时，两条相邻边在该点给出同一个 $x$，交点重复，配对出错 (p3)。按顶点两侧的走向分两类：

#table(
  columns: (auto, auto, 1fr),
  align: (left, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [顶点类型], [应计交点], [处理],
  table.hline(stroke: 0.5pt),
  [局部极值顶点（两邻边同在扫描线一侧）], [$2$], [不处理，两条边在该行都有效],
  [单调顶点（两邻边分居扫描线两侧）], [$1$], [缩短一条边，使该行只与一条边相交],
  table.hline(stroke: 0.5pt),
)
边覆盖半开区间 $[y_min, y_max)$，“$y = y_max$ 这一行不算这条边”。极值顶点因此保留两个交点，单调顶点只剩一个，与上表一致。

=== 算法步骤

+ 初始化：构造 ET（按 $y_min$ 分桶），AET 置空 (p6)。
+ 取第一个非空桶，把桶内的边按 $x$ 有序插入 AET。
+ 取 AET 中结点两两配对，填充每对之间的区间；随后删除 $y = y_max$ 的边。
+ $y_(i+1) = y_i+1,$对$x_(i+1) = x_i + 1/k$计算,修改AET表；把 ET 中$y = y_(i+1)$桶内的边有序插入 AET。
+ AET 非空转第 3 步，否则结束。


=== 演算示例

取六边形 $A(1,1), B(9,1), C(11,4), D(9,7), E(3,7), F(1,4)$。水平边 $A B$、$D E$ 不入表，其余四条边构成 ET (p4–6)：

#image-text(
  block[
    #align(center)[#et-figure]
    #v(0.15em)
    #align(center)[#text(size: 9pt)[水平边不入表；四条斜边按下端点的 $y$ 值分桶。]]
  ],
  [
    #set text(size: 10pt)
    #table(
      columns: (auto, auto, auto, auto),
      align: (center, center, center, center),
      stroke: none,
      table.hline(stroke: 0.5pt),
      [桶 $y$], [边], [$y_max$], [$x_(y_min)$，$1/k$],
      table.hline(stroke: 0.5pt),
      [$1$], [$F A$], [$4$], [$1$，$0$],
      [$1$], [$B C$], [$4$], [$9$，$2/3$],
      [$4$], [$E F$], [$7$], [$3$，$-2/3$],
      [$4$], [$C D$], [$7$], [$11$，$-2/3$],
      table.hline(stroke: 0.5pt),
    )
  ],
)
逐行执行（区间给实数，像素取舍按取整规则）：

#table(
  columns: (auto, 1fr, 1fr),
  align: (center, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [$y$], [AET（$x$ 递增）], [填充区间],
  table.hline(stroke: 0.5pt),
  [$1$], [$F A: 1$；$B C: 9$], [$[1, 9]$],
  [$2$], [$1$；$9 + 2/3 = 29/3$], [$[1, 29/3]$],
  [$3$], [$1$；$31/3$], [$[1, 31/3]$],
  [$4$], [$1$；$11$（填完删 $F A$、$B C$，并入 $E F:3$、$C D:11$）], [$[1, 11]$],
  [$5$], [$7/3$；$31/3$], [$[7/3, 31/3]$],
  [$6$], [$5/3$；$29/3$], [$[5/3, 29/3]$],
  [$7$], [$1$；$9$（填完删尽，AET 空）], [$[1, 9]$],
  table.hline(stroke: 0.5pt),
)

$y = 1$ 与 $y = 7$ 两行分别是下底与上底：水平边不入表，但两端的两条斜边在该行各给一个交点，正好补出整条底边。$y = 4$ 是顶点 $C$、$F$ 所在行：两条下边在此结束、两条上边在同一点进入，交点总数仍为 $2$，说明顶点各计一次。

=== 其他填充算法

- *边缘填充*：任意顺序处理每条边，求出它与扫描线的交点 $x$，把 $x$ 右侧所有像素取反；扫描线上一段被取反奇数次，自然保留。算法极简，但复杂图形中像素可能被访问多次 (p7)。
- *栅栏填充*：取一条过某顶点且垂直于扫描线的“栅栏”直线，只把交点与栅栏之间的像素取反；重复访问减少，但未消除 (p8)。
- *边标志*：两步——先用特殊颜色勾出边界（打标记），再沿扫描线把成对标记之间的区间置填充色；软件实现速度与 AET 相当，硬件实现后快得多 (p9)。
- OpenGL 只保证正确填充凸多边形；凹多边形须先剖分成三角形，GLU 提供该功能 (p24)。

== 区域填充

=== 区域、种子与两种表示

- *区域*（region）：已表示成点阵形式的填充图形，是相互连通的一组像素 (p11)。
- *区域填充*（area fill）：从区域内某个像素（*种子点*，seed）出发，由内向外把填充色扩展到整个区域 (p11)。
- 按判据分两类：*边界填充*（boundary-fill）与*泛填充*（flood-fill），合称*种子填充*（seed fill）。

#table(
  columns: (auto, auto, 1fr),
  align: (left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [表示法], [列举的对象], [对应算法与终止判据],
  table.hline(stroke: 0.5pt),
  [*边界表示法*], [区域边界上的像素], [边界填充，遇到边界颜色即停],
  [*内点表示法*], [区域内全部像素], [泛填充，遇到非“原内部色”即停],
  table.hline(stroke: 0.5pt),
)

判据方向要分清：边界填充问“是不是边界色”，泛填充问“是不是原来的内部色”。两者都还要再排除“已经是填充色”的像素，否则同一像素被反复入栈 (p15, p20–21)。

=== 四连通与八连通

- *4-邻接点*：$(x+1, y)$、$(x-1, y)$、$(x, y+1)$、$(x, y-1)$ 四个方向。
- *8-邻接点*：4 个方向再加 4 个对角方向。
- *4-连通区域*：区域内任意两点都可由 4-邻接路径连通；8-连通区域同理 (p13)。
- 连通性决定填充结果：4 连通填充走不过对角相接的缝隙，8 连通能穿过去；边界按 4 连通画而内部按 8 连通填，就会从对角缝漏出区域 (p14)。
- 实用约定：4 连通内部要用 8 连通边界围住（对偶关系），且边界必须闭合，否则递归会溢出区域 (p13–14, p23)。

=== 种子填充：栈实现

输入：种子 $(x, y)$、填充色、判据色（边界色或内部原色）(p15–16, p20)。步骤：

+ 种子入栈。
+ 栈非空时循环：栈顶出栈，置为填充色。
+ 检查该像素的 4（或 8）个邻接点；满足判据且尚未填成填充色的邻接点入栈。

判据只差一个条件 (p21)：

- 边界填充：当前像素满足 current != boundary 且 current != fill 时入栈。
- 泛填充：当前像素满足 current == oldColor 时入栈。

特点与代价 (p16)：

- 边界填充能处理带内孔的平面区域：遇到任何边界色都停，孔洞边界同样是边界色。
- 区域内每个像素都引起一次进出栈，栈深与像素数同阶，费时费内存；递归写法还会爆栈。
- 改进方向：沿扫描线成段填充，即扫描线种子算法。

=== 扫描线种子填充

- *不间断区间*（span）：一条扫描线上相邻、同属该区域的一组像素 (p18)。
- 每个区间只保留一个种子入栈，栈元素数从“像素数”降为“区间数” (p18)。

过程 (p18–19)：

+ 从种子出发，向左右扩展到边界或非区域色为止，填满这一整段。
+ 在上下两条扫描线上，找出与该段连通（有重叠或对角相邻）的各区间。
+ 每个区间取一个种子入栈。
+ 栈非空则取一个种子转第 1 步。

与逐像素版本相比，填充结果相同，省掉大量重复入栈，栈尺寸小得多 (p18)。


== 字符


=== 点阵字符

- 定义：每个字符一张点阵位图，$1$ 表示笔画经过该位（置字符色），$0$ 表示不经过（置背景色).
- 存储：位图阵列，每字符占固定比特数（如 $12 times 16$ 位).
- 适用：字号固定、刷新频繁的小字号屏幕显示，以及存储受限的嵌入式设备。

=== 矢量字符

- 定义：用直线段与曲线段描述字符轮廓或笔画，字库记录笔画信息而不是整幅位图.
- 存储：端点坐标加连线命令.
- 显示：解释笔画信息，光栅化后写入帧缓存；多一道工序，但可先对端点做变换.
- 适用：大字、多字号、需要缩放与变形的场合，如标题、印刷与排版系统。
- *方向编码式字符*：用 8 个方向码串表示笔画走向，如字母 B 记作 000012344400012344440666666.
#image("/assets/image-3.png")
=== 点阵与矢量对比

#table(
  columns: (auto, 1fr, 1fr),
  align: (left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [], [点阵字符], [矢量字符],
  table.hline(stroke: 0.5pt),
  [字符变换], [对像素变换，图像失真], [对端点变换，不失真],
  [占用空间], [大], [少],
  [轮廓字形法], [欠缺，放大会露锯齿], [美观],
  [显示], [易于显示，直接写帧缓存], [需光栅化后才能显示],
  table.hline(stroke: 0.5pt),
)


字符生成的三条路径：

+ 点阵：检索位图，写入帧缓存 (p27)。
+ 矢量：解释笔画，光栅化，写入帧缓存 (p29–31)。
+ 方向编码：按码串逐段画线，直接写入 (p28)。
