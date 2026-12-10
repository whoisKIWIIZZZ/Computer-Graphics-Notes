#import "@preview/cetz:0.4.2"
#import "prem.typ": image-text
#let clip-figure = cetz.canvas(length: 0.38cm, {
  import cetz.draw: *
  set-style(
    stroke: (paint: black, thickness: 0.7pt, join: "round"),
    mark: (scale: 0.8, fill: black, stroke: (paint: black, thickness: 0pt)),
  )

  let win = (paint: black, thickness: 0.7pt)
  let ghost = (paint: luma(160), thickness: 0.6pt, dash: "dashed")
  let cur = (paint: black, thickness: 0.9pt)
  let active = (paint: black, thickness: 1.4pt)

  let W = ((0, 0), (4, 0), (4, 4), (0, 4))
  let Tri = ((-2, 1), (2, 5), (6, 1))
  let L = ((0, 3), (2, 5), (6, 1), (0, 1))
  let R = ((2, 5), (4, 3), (4, 1), (0, 1), (0, 3))
  let T = ((1, 4), (3, 4), (4, 3), (4, 1), (0, 1), (0, 3))

  let panel(ox, oy, title) = {
    let pt(p) = (p.at(0) + ox, p.at(1) + oy)
    // 窗口底色
    line(..W.map(pt), close: true, fill: luma(242), stroke: none)
    // 上一级形状：灰色虚线
    // 当前形状：黑色实线
    // 窗口边框
    line(..W.map(pt), close: true, stroke: win)
    // 标题
    content((ox + 2, oy + 5.9), text(size: 8pt, weight: "bold")[#title], anchor: "south")
  }

  let poly(pts, ox, oy, stroke, fill: none) = {
    line(..pts.map(p => (p.at(0) + ox, p.at(1) + oy)), close: true, fill: fill, stroke: stroke)
  }
  let dot(pts, ox, oy) = {
    for p in pts { circle((p.at(0) + ox, p.at(1) + oy), radius: 0.06, fill: black, stroke: none) }
  }
  let lab(p, ox, oy, body, anchor) = content(
    (p.at(0) + ox, p.at(1) + oy),
    text(size: 7pt, body),
    anchor: anchor,
    frame: "rect", fill: white, stroke: none, padding: 0.02,
  )

  // (a) 输入
  panel(0, 0, [(a) 输入])
  poly(Tri, 0, 0, cur)
  dot(Tri, 0, 0)
  lab((-2, 1), 0, 0, [$A$], "north-east")
  lab((2, 5), 0, 0, [$B$], "south")
  lab((6, 1), 0, 0, [$C$], "west")

  // (b) 左裁剪；下不变
  panel(9.5, 0, [(b) 左裁剪])
  poly(Tri, 9.5, 0, ghost)
  poly(L, 9.5, 0, cur)
  dot(L, 9.5, 0)
  line((9.5 + 0, -0.3), (9.5 + 0, 5.4), stroke: active)
  lab((0, 5.5), 9.5, 0, [左 $x=0$], "south-east")
  lab((3.9, 0.45), 9.5, 0, [下：不变], "east")

  // (c) 右裁剪
  panel(0, -7, [(c) 右裁剪])
  poly(L, 0, -7, ghost)
  poly(R, 0, -7, cur)
  dot(R, 0, -7)
  line((4, -7 - 0.3), (4, -7 + 5.4), stroke: active)
  lab((4.15, 5.5), 0, -7, [右 $x=4$], "south-west")

  // (d) 上裁剪
  panel(9.5, -7, [(d) 上裁剪])
  poly(R, 9.5, -7, ghost)
  poly(T, 9.5, -7, cur)
  dot(T, 9.5, -7)
  line((9.5 - 0.3, -7 + 4), (9.5 + 4.3, -7 + 4), stroke: active)
  lab((4.2, 4.18), 9.5, -7, [上 $y=4$], "west")
})

= 多边形裁剪
输入 $n$ 个顶点，输出的是*顶点表*；裁一个多边形可以产生多个互不相连的多边形.
- 特例：凸多边形被矩形窗口裁剪，结果最多仍是*一个*凸多边形。原因是两个凸集之交仍是凸集，凸集边界是一条闭合曲线，不可能分裂成多块 (p3)。
- 反例：凹多边形裁剪后可能分裂成若干块，块数取决于凹边与窗口边的相交情况 (p3)。

trivial:先把它拆成若干三角形（*三角化*，tessellation），再逐个三角形裁剪；三角形是凸的，每个三角形最多产出一个凸结果 (p5)。

- 三角化同时让填充变简单：三角形是光栅化与插值的基本单元 (p5)。
- 工具支持：GLU 库自带 tessellation 代码 (p5)。
- 代价是顶点数与后续处理量增加，且三角形之间的公共边会留下内部接缝 (p5)。

== Sutherland-Hodgman 算法



=== 四种情形与输出规则

一条窗口边（连同延长线）把平面分成*可见侧*与*不可见侧*。对多边形的每条边，设起点为 $S$、终点为 $P$，则 $S$ 与 $P$ 相对裁剪线的位置组合只有四种，输出规则各不相同 (p13–14)：

#table(
  columns: (auto, auto, auto, 1fr),
  align: (center, center, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [情形], [$S$], [$P$], [输出],
  table.hline(stroke: 0.5pt),
  [（1）内—内], [内], [内], [仅输出顶点 $P$],
  [（2）外—外], [外], [外], [输出 0 个顶点],
  [（3）内—外], [内], [外], [仅输出交点 $I$],
  [（4）外—内], [外], [内], [输出交点 $I$ 与顶点 $P$],
  table.hline(stroke: 0.5pt),
)
编程时不必分四种几何图形，只需一个*内测函数* $f$，约定 $f(P) >= 0$ 为可见 (p13–14)。对矩形窗口 $[x_min, x_max] times [y_min, y_max]$：

#table(
  columns: (auto, auto, auto),
  align: (center, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [裁剪边], [可见条件], [内测函数 $f$],
  table.hline(stroke: 0.5pt),
  [左 $x = x_min$], [$x >= x_min$], [$x - x_min$],
  [右 $x = x_max$], [$x <= x_max$], [$x_max - x$],
  [下 $y = y_min$], [$y >= y_min$], [$y - y_min$],
  [上 $y = y_max$], [$y <= y_max$], [$y_max - y$],
  table.hline(stroke: 0.5pt),
)

$f$ 沿线段 $S P$ 是线性的，所以交点参数可以直接由端点函数值插出：

$ t = frac(f(S), f(S) - f(P)), quad I = S + t (P - S). $

- 分母 $f(S) - f(P) = 0$ 表示 $S P$ 与裁剪线平行，此时不会进入循环.
- $t in (0, 1)$ 恒成立，因为一内一外意味着 $f(S), f(P)$ 异号 (p14)。
#import "prem.typ": image-text
#image-text(image("/assets/image-6.png"),[
对一条裁剪边，按以下步骤重写顶点表:

+ 取多边形顶点表 $v_1, ..., v_n$，令 $S = v_n$，输出表置空。
+ 依次取 $P = v_1, v_2, ..., v_n$，对每条边 $S P$ 查上表，把该输出的顶点追加到输出表。
+ 判断完一条边后令 $S = P$，继续下一条边；回到 $v_1$ 时结束（闭合）。
+ 输出表就是下一级裁剪器的输入表；四条边串完即为最终结果 (p12)。


])

=== 算例：三角形被窗口裁剪

窗口 $[0,4] times [0,4]$，三角形 $A(-2,1) -> B(2,5) -> C(6,1)$，按“左、下、右、上”逐级裁剪（顶点表按顺序书写）(p16–20)：

#image-text(
  block[
    #align(center)[#clip-figure]
    #v(0.15em)
    #align(center)[#text(size: 9pt)[按左、下、右、上逐级裁剪；灰色虚线为上一级形状。]]
  ],
  [
    #set text(size: 10pt)
    #table(
      columns: (auto, 1fr),
      align: (left, left),
      stroke: none,
      table.hline(stroke: 0.5pt),
      [裁剪边], [输出顶点表],
      table.hline(stroke: 0.5pt),
      [输入], [$(A(-2,1), B(2,5), C(6,1))$],
      [左 $x >= 0$], [$( (0,3), B(2,5), C(6,1), (0,1) )$],
      [下 $y >= 0$], [同上，全在可见侧],
      [右 $x <= 4$], [$( (2,5), (4,3), (4,1), (0,1), (0,3) )$],
      [上 $y <= 4$], [$( (1,4), (3,4), (4,3), (4,1), (0,1), (0,3) )$],
      table.hline(stroke: 0.5pt),
    )
  ],
)

关键是中间两级，逐条边对照四种情形（右边界 $f = 4 - x$）：

- 边 $(0,3) -> (2,5)$：$f = 4, 2$，内—内，输出 $(2,5)$。
- 边 $(2,5) -> (6,1)$：$f = 2, -2$，内—外，$t = frac(2, 2+2) = 0.5$，输出交点 $(4,3)$。
- 边 $(6,1) -> (0,1)$：$f = -2, 4$，外—内，$t = frac(2, 2+4) = frac(1,3)$，输出交点 $(4,1)$ 与终点 $(0,1)$。
- 边 $(0,1) -> (0,3)$：两端 $f = 4, 4$，内—内，输出 $(0,3)$。

结果六边形 $(1,4), (3,4), (4,3), (4,1), (0,1), (0,3)$ 面积为 $11$，等于原三角形面积 $16$ 减去被裁掉的三个角（$1 + 2 + 2$），可用作自检 (p17–20)。

注意顶点数在流水线上是*先增后减*的：裁剪会插入交点（左边界把 3 个顶点变成 4 个），随后的边界又会合并顶点。中间表变长是正常现象 (p16–20)。

== 凹多边形
#table(
  columns: (auto, 1fr),
  align: (left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [办法], [做法与评价],
  table.hline(stroke: 0.5pt),
  [分割], [先把凹多边形拆成若干凸多边形（通常用三角形），再分别裁剪；实现简单，但顶点增多、公共边需处理 (p5, p21)],
  [改算法], [沿任意一条窗口边检查顶点表，把落在该边上的交点按正确次序两两配对连接，可消除多余连线 (p21)],
  [Weiler-Atherton], [按边界追踪生成多个结果多边形，是最彻底的做法 (p21)],
  table.hline(stroke: 0.5pt),
)

=== Weiler-Atherton

+ 求多边形边界与窗口边界的全部交点，按“进入窗口/离开窗口”把交点标为入点与出点。
+ 从任一入点出发，沿多边形边向前走。
+ 走到出点时转向，沿窗口边界向前走，直到遇到下一个入点。
+ 在入点处再转回多边形边，如此交替，直到回到起始点，绕出的每一圈就是一个裁剪结果多边形。
+ 从所有未访问的入点重复，得到全部结果块。
