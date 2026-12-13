#import "prem.typ": mono

= 顶点数组、多面体与仿射变换


== 顶点数组

=== 六种数组

顶点数据放在客户程序的数组里，绘制时一次调用提交整批数据，取代显示回调里成百上千次逐顶点的 #mono[glVertex3f]、#mono[glColor3f] 调用 (p2)。支持六种数组 (p2)：

#table(
  columns: (auto, auto, auto),
  align: (left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [数组], [启用常量], [指针函数],
  table.hline(stroke: 0.5pt),
  [顶点 vertices], [#mono[GL_VERTEX_ARRAY]], [#mono[glVertexPointer]],
  [颜色 colors], [#mono[GL_COLOR_ARRAY]], [#mono[glColorPointer]],
  [索引颜色 color indices], [#mono[GL_INDEX_ARRAY]], [#mono[glIndexPointer]],
  [法向 normals], [#mono[GL_NORMAL_ARRAY]], [#mono[glNormalPointer]],
  [纹理坐标 texture coordinates], [#mono[GL_TEXTURE_COORD_ARRAY]], [#mono[glTexCoordPointer]],
  [边标志 edge flags], [#mono[GL_EDGE_FLAG_ARRAY]], [#mono[glEdgeFlagPointer]],
  table.hline(stroke: 0.5pt),
)

立方体例子只用顶点与颜色 (p2)。数组是*客户端状态*（client state），必须用 #mono[glEnableClientState] 打开，绘制前完成、结束后用 #mono[glDisableClientState] 关闭；服务器端状态（光照、纹理）才用 #mono[glEnable]，两者不可混用 (p3)。

=== 指针函数与索引绘制

#mono[glVertexPointer(3, GL_FLOAT, 0, vertices)] 的四个参数与数组一一对应 (p3)：

- 分量个数 size：顶点取 $3$（$x, y, z$），颜色取 $3$（$R, G, B$），二维顶点取 $2$；
- 分量类型 type：例子统一取 #mono[GL_FLOAT]；
- 步长 stride：相邻顶点起始地址的字节差，$0$ 表示紧密连续存放；
- 数组首地址 pointer。

颜色数组对称地写成 #mono[glColorPointer(3, GL_FLOAT, 0, colors)] (p3)。立方体 $8$ 个顶点、$6$ 个面，每面四个索引共 $24$ 个字节，相邻四个索引描述一个面 (p4)：

#table(
  columns: (auto, auto, auto, auto),
  align: (left, left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [面], [四个顶点索引], [面], [四个顶点索引],
  table.hline(stroke: 0.5pt),
  [1], [$0, 3, 2, 1$], [2], [$2, 3, 7, 6$],
  [3], [$0, 4, 7, 3$], [4], [$1, 2, 6, 5$],
  [5], [$4, 5, 6, 7$], [6], [$0, 1, 5, 4$],
  table.hline(stroke: 0.5pt),
)

#mono[glDrawElements(mode, count, type, indices)]：mode 为图元类型，count 为索引个数，type 为索引类型（#mono[GL_UNSIGNED_BYTE] 表示每索引一字节），indices 为索引数组首地址 (p5)。两种画法：

+ 方法一：对 $i = 0..5$ 循环，mode 取 #mono[GL_POLYGON]、count 取 $4$，indices 指向 #mono[cubeIndices] 中偏移 $4 i$ 字节处，$6$ 次调用各画一个四边形；
+ 方法二：一次 #mono[glDrawElements(GL_QUADS, 24, GL_UNSIGNED_BYTE, cubeIndices)]，$24$ 个索引自动切成 $6$ 个四边形，只一次函数调用。

索引数组让顶点只存一份：$24$ 个面角对应 $8$ 个顶点；三角形化后索引数为 $3 F$，顶点数仍为 $V$.

=== 交错数组

stride 不为 $0$ 时，各数组交错存在同一结构体数组里：每个顶点 $24$ 字节（位置 $3$ 个 float 加颜色 $3$ 个 float）时，位置从首地址开始、颜色从第 $3$ 个 float 开始，两个指针的 stride 都填 $24$ (p3)。好处是一次内存遍历同时取到位置与颜色，缓存局部性优于两套独立数组；代价是增删一种属性要改所有 stride (p3)。

== 面法向与点法向

=== 面法向

给出网格顶点与连接信息时还应给出每个面的法向 (p6)。若某面上连续三点为 $V_1, V_2, V_3$，该面所在平面的法向为 (p8)

$ n = (V_1 - V_2) times (V_3 - V_2). $


- 面法向对应平坦显示：整个面共用一个法向，面内光照结果恒定 (p8)。

=== 点法向

点法向是共享该顶点的各面法向的平均 (p7)。设顶点 $P$ 周围的面法向为 $n_1, dots, n_k$，则

$ n_P = frac(n_1 + dots + n_k, norm(n_1 + dots + n_k)). $

先求和再单位化，不能先各自单位化后平均而不归一；面法向未归一化时模长正比于面积，求和即面积加权平均，正好抑制狭长面的噪声 (p7)。

OpenGL 采用*点法向*（vertex normal）而非面法向 (p6)：裁剪算法逐顶点工作，法向作为顶点属性最易传递；明暗处理在顶点处求光强再插值，需要每顶点一个法向；法向与颜色、坐标一样进入顶点数组，随顶点被同一矩阵搬运 (p6)。同一网格因此有两种外观：每顶点存面法向的拷贝得到硬边，存相邻面平均得到光滑曲面，立方体的角看上去像被磨圆 (p6–7)。

=== Newell 方法

简单叉积有两个问题：所取两向量几乎平行时叉积接近零向量，数值不稳定；多边形不严格共面时任取三点所得法向不具代表性 (p9)。*Newell 方法*（Martin Newell）用全部顶点求平均意义下的法向，顶点依次为 $(x_i, y_i, z_i)$，$i = 0, dots, N-1$，下标按 $N$ 取模 (p9)：

- $n_x = sum_(i=0)^(N-1) (y_i - y_(i+1))(z_i + z_(i+1))$
- $n_y = sum_(i=0)^(N-1) (z_i - z_(i+1))(x_i + x_(i+1))$
- $n_z = sum_(i=0)^(N-1) (x_i - x_(i+1))(y_i + y_(i+1))$

== 多面体

=== 定义与 Euler 公式

*多面体*（polyhedron）是由简单表面（平面）构造的连通网格，围成有限体积的封闭实体 (p10)：每边恰由两个面共享；每顶点至少三条边；两面要么不交，要么只交于公共边或顶点。四面体是多面体；环面只有各面均为平面时才是，曲面环面不算 (p10)。

简单多面体的顶点数 $V$、面数 $F$、边数 $E$ 满足 
$ V - E + F = 2,$非简单多面体用*扩展 Euler 公式* (p11)：

$ V - E + F = H + 2 (C - G), $

$H$ 为平面上的孔洞数，$C$ 为独立多面体个数，$G$ 为被贯穿的孔洞数；$C = 1$ 时化简为 $V - E + F = 2 + H - 2 G$ 
=== Schlegel 图

视点放在多面体外、恰在过某一面中心的法线上作中心投影，得到 *Schlegel 示意图* (p12)。被选中的面投影成最外圈边界，其余面落在它内部，整张图是平面图；投影不改变连接关系，$V, E, F$ 不变，Euler 公式照用 (p12–13)。正多面体的 Schlegel 图是正多边形的规则剖分，正四面体为三角形内接一点连三条边 (p13)。

=== 五种正多面体

*正多面体*（regular polyhedron）要求各面全等且都是正多边形，满足条件的只有五种，称 *Platonic 体* (p14)：

#table(
  columns: (auto, auto, auto, auto),
  align: (left, center, center, center),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [名称], [$V$], [$E$], [$F$],
  table.hline(stroke: 0.5pt),
  [正四面体 tetrahedron], [$4$], [$6$], [$4$],
  [正六面体 cube], [$8$], [$12$], [$6$],
  [正八面体 octahedron], [$6$], [$12$], [$8$],
  [正十二面体 dodecahedron], [$20$], [$30$], [$12$],
  [正二十面体 icosahedron], [$12$], [$30$], [$20$],
  table.hline(stroke: 0.5pt),
)


== 仿射变换与变换的作用

- *变换*（transformation）把点映到点、向量映到向量；*线性变换*（linear transformation）满足 $f(alpha p + beta q) = alpha f(p) + beta f(q)$，可写成矩阵乘法 $v = A u$ (p18–p20)。
- *仿射变换*是线性变换加平移，保持共线性与平行性，一般不保角度和长度；刚体变换（旋转、平移）保长度与角度，缩放、错切不保 (p21)。
- 仿射变换只需变换线段端点，中间点由光栅化插值，因此流水线只对顶点做变换
- 变换的三种作用：*建模*（基本体经缩放、旋转、平移拼出场景）、*观察*（把世界反向变换到相机坐标，等价于移动相机）、*动画*（每帧只改矩阵参数，几何数据不变）
- 平移、旋转、缩放、错切的 $4 times 4$ 齐次矩阵，复合顺序、绕任意点旋转，以及 Q2 的完整分析见 C17。
