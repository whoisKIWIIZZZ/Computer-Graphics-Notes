#import "@preview/cetz:0.4.2"
#import "prem.typ": image-text
= 多边形扫描转换与内外测试
== 纹理进阶

纹理坐标、采样与滤波见 C9；这里只区分贴图改的是*着色法向*还是*顶点位置* (p2–4)。

#table(
  columns: (auto, auto, auto, 1fr),
  align: (left, center, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [技术], [修改对象], [轮廓], [效果与代价],
  table.hline(stroke: 0.5pt),
  [法线贴图 normal], [法向（取自高模）], [不变], [低模得到高模的光照细节],
  [位移映射 displacement], [顶点位置], [改变], [几何量大，需足够细分],
  [VDM], [顶点位置（随视线）], [改变], [解决遮挡与轮廓，可硬件加速],
  table.hline(stroke: 0.5pt),
)

- *位移映射*（displacement mapping）：顶点沿法向真正移动，三角片被推离原表面，轮廓与自遮挡正确，代价是需足够细分 (p2)。
- *法线贴图*：法向取自高分辨率模型贴到低模上，只改着色法向、不改轮廓；*虚拟位移贴图*用 pixel shader 做局部形变加阴影，效果更好而几何开销远小于位移映射 (p3)。
- *视相关位移映射*（view-dependent displacement mapping, VDM）：位移量随视线查表变化，解决位移映射的遮挡与轮廓问题，可硬件加速实时 (p4)。
- 判据：轮廓是否改变 —— 要真实轮廓用位移类，只补光照细节用法线贴图 (p2–4)。


// 非零环绕数规则示意：左栏 p 在外部（W=0），右栏 p 在内部（W=1）
#let winding-figure = layout(size => cetz.canvas(length: size.width / 11.6, {
  import cetz.draw: *
  set-style(
    stroke: (paint: black, thickness: 0.5pt, join: "round"),
    mark: (scale: 1.0, fill: black, stroke: (paint: black, thickness: 0pt)),
  )

  let panel(off, inside: false) = {
    let A = (2.4 + off, 4.2)
    let B = (0.8 + off, 2.0)
    let C = (4.2 + off, 1.0)
    let D = (4.2 + off, 3.0)
    line(A, B, C, D, close: true, fill: luma(242), stroke: (paint: black, thickness: 0.5pt, join: "round"))
    let p = if inside { (1.9 + off, 2.7) } else { (0.3 + off, 2.7) }
    line(p, (5.0 + off, 2.7), mark: (end: ">"), stroke: (paint: black, thickness: 0.6pt))
    circle(p, radius: 0.075, fill: black, stroke: none)
    content((p.at(0), p.at(1) - 0.26), text(size: 9pt)[$p$], anchor: "north")
    for (a, b) in ((A, B), (B, C), (C, D), (D, A)) {
      mark((a, 50%, b), b, symbol: ">")
    }
    if inside {
      circle((4.2 + off, 2.7), radius: 0.075, fill: white, stroke: (paint: black, thickness: 0.7pt))
      content((4.55 + off, 2.95), text(size: 9pt)[$+1$], anchor: "south")
    } else {
      circle((1.309 + off, 2.7), radius: 0.075, fill: white, stroke: (paint: black, thickness: 0.7pt))
      circle((4.2 + off, 2.7), radius: 0.075, fill: white, stroke: (paint: black, thickness: 0.7pt))
      content((1.309 + off, 2.42), text(size: 9pt)[$-1$], anchor: "north")
      content((4.55 + off, 2.95), text(size: 9pt)[$+1$], anchor: "south")
    }
  }

  panel(0, inside: false)
  panel(6.0, inside: true)
  content((2.5, 0.38), text(size: 9pt)[(a)$p$在外部，$W=0$], anchor: "center")
  content((8.5, 0.38), text(size: 9pt)[(b)$p$在内部，$W=1$], anchor: "center")
}))

== 多边形:内外测试

问题：给定点$p$与多边形边界，判断$p$在内还是外。



- 奇偶规则
  - 从待判点$p$向任意方向引一条射线,统计该射线与多边形各边的交点数目$N$;$N$奇,$p$内部;$N$偶,$p$外部。
- 非零环绕数规则（nonzero winding number rule）还要看穿越方向 (p21)：
  #image-text(winding-figure, [
    + 先把多边形的每条边看成*有向矢量*，如图。
    + 令环绕数$W = 0$(p21)。
    + 从$p$引一条射线，沿射线方向前进，统计穿过射线的边，并按穿越方向累计 (p21)。
    + 边自*右向左*穿过射线时$W$加$1$；自*左向右*穿过时$W$减$1$(p21)。
    + 所有相关边处理完，$W != 0$则$p$为内部点，$W = 0$则$p$为外部点 (p21)。
  ])

设$cal(E)$为多边形的边集，射线取$+x$方向：

$W(p) = sum_(i in cal(E)) s_i, quad s_i = +1 "（右→左）", quad s_i = -1 "（左→右）".$

- 环绕数可正可负，判定只看它是否为零；绕两圈记$2$，反着绕一圈记$-1$，都算内部 (p21)。
- 边不定向就无法谈“左穿”“右穿”，非零规则的第一步不能省 (p21)。

=== 五角星：两规则结论相反

把五角星按一笔画顺序连成自交多边形，取三个点：$A$在星形之外，$B$在某个星角内，$C$在中央五边形内 (p22)。

#table(
  columns: (auto, auto, auto, 1fr),
  align: (left, center, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [点], [交点数$N$], [环绕数$W$], [两条规则的结论],
  table.hline(stroke: 0.5pt),
  [$A$（星外）], [$0$或$2$], [$0$], [都判外部，一致],
  [$B$（星角内）], [$1$], [$1$], [都判内部，一致],
  [$C$（中央区）], [$2$], [$2$], [奇偶判外，非零判内，相反],
  table.hline(stroke: 0.5pt),
)

原因：中央区被边界*绕了两周*。射线穿过它时交点成对出现，$N$为偶数，奇偶规则判外部；而两圈同向累计，环绕数为$2$，非零规则判内部 (p22)。

结论：两条规则只在*自交*或*边界重合*时才可能给出不同答案；对不自交的简单多边形，二者等价 (p20–22)。答题时先各自说定义，再用五角星中央点说明分歧来源：一个数“交了几个”，一个数“绕了几圈、朝哪绕”。


== 环与曲线边界

- *环*：由有序、有向边组成的面的一条封闭边界；沿环前进时，其左侧总是面内，右侧总是面外。
- *体*（body）：由封闭表面围成的三维空间。环定面、面围体，是后面实体造型的边界描述基础。
- *曲线边界*的填充：求交中包含非线性边界，不能只用直线求交公式。对简单曲线，先算出曲线与当前扫描线相对两侧的两个交点，再填充这两侧边界点之间的水平像素区间。
- 曲线与扫描线可能有多于两个交点（波浪形），这时要按交点排序后成对填充，与直线边界同理。

== 图像填充

用一幅图案填充平面区域，四种方式：均匀着色、位图不透明、位图透明、像素图填充。

+ 均匀确定区域内要填的像素点。
+ 对每个像素，查询图案位图的对应位置。
+ 写像素：透明方式下图案值$1$写前景色、$0$不改变原像素；不透明方式下$1$写前景色、$0$写背景色。

- 关键在*区域与图案的位置对应*：图案为$M times N$位图，用数组存放；对区域内像素$(x, y)$的横、纵坐标分别对$M$、$N$取余，用余数作为图案数组的下标取值，即图案平铺 (p26)。
- 先求出区域与当前扫描线的相交区间，再在区间内逐像素取图案值，避免对整个屏幕做测试.

== X-扫描线算法

- 求多边形顶点的最小与最大$y$值，得$y_min$、$y_max$，$y$从$y_min$到$y_max$，每次取一条扫描线.
  - 求交：扫描线$y = e$与每条非水平边求交点横坐标。
  - 排序：把该扫描线上的所有交点按$x$升序排列。
  - 配对：排序后第$1$、$2$个交点配成一段，第$3$、$4$个配成一段，依此类推；奇数个交点说明顶点或水平边处理有误。
  - 填色：对每段区间按取整规则逐像素置色 (p30)。

设边两端为$(x_1, y_1)$、$(x_2, y_2)$且$y_1 != y_2$，扫描线$y$上的交点：
$x = x_1 + (y - y_1) frac(x_2 - x_1, y_2 - y_1).$


其中$m$为边的斜率，斜率的倒数就是每前进一条扫描线$x$的增量。水平边$y_1 = y_2$不参与求交.

=== 交点取整与取舍规则

四舍五入在这里不可用,目标是*生成的像素全部落在多边形内*

- *小数横坐标*：交点横坐标为小数,若该交点在*左边界*上则向右取整，在*右边界*上则向左取整;
- *边界像素*：填$[x_L, x_R)$而不填$x_R$;
- *顶点相交*：扫描线正好穿过顶点时，要保证交点正确配对.
  - 共享该顶点的两条边分居扫描线*两侧*：交点只算$1$个。
  - 两条边在扫描线*同侧*：只看这两条边*另一个端点*的$y$值，数其中大于顶点$y$的个数$n$，$n = 0, 1, 2$就分别取$0, 1, 2$个交点 (p34)。
    #block(breakable: false)[
    #table(
      columns: (auto, auto, auto, 1fr),
      align: (left, center, center, left),
      stroke: none,
      table.hline(stroke: 0.5pt),
      [顶点类型], [两条邻边], [交点数], [$n$：另一端点$y$大于顶点$y$的个数],
      table.hline(stroke: 0.5pt),
      [局部极大], [都在下方], [$0$], [$0$],
      [单调穿过], [一上一下], [$1$], [$1$],
      [局部极小], [都在上方], [$2$], [$2$],
      table.hline(stroke: 0.5pt),
    )
    ]

=== 手算示例

三角形$A(2,1)$、$B(10,1)$、$C(6,9)$，扫描线从$y_min = 1$到$y_max = 9$。$A B$水平，不求交；$A C$上$x = 2 + (y - 1)/2$，$B C$上$x = 10 - (y - 1)/2$(p30)。

#block(breakable: false)[
#table(
  columns: (1fr, 1fr, 1fr, 1fr),
  align: (center, center, center, center),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [$y$], [两交点$x$], [填充像素], [像素个数],
  table.hline(stroke: 0.5pt),
  [$2$], [$2.5, 9.5$], [$3$–$8$], [$6$],
  [$4$], [$3.5, 8.5$], [$4$–$7$], [$4$],
  [$6$], [$4.5, 7.5$], [$5$–$6$], [$2$],
  [$8$], [$5.5, 6.5$], [不填], [$0$],
  table.hline(stroke: 0.5pt),
)
]

- 取整：左边界交点$2.5$向右取整为$3$，右边界交点$9.5$向左取整为$9$；区间左闭右开，故$y = 2$填$3$到$8$，边界像素$9$留空 (p31–33)。
-$y = 8$时两交点取整后同为$6$，区间为空，一个像素也不填；$y = 1$与水平边$A B$重合，整条扫描线跳过；$y = 9$过顶点$C$，两条邻边都在下方（局部极大），计$0$个交点 (p31–34)。
