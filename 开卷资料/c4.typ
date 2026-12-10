#import "prem.typ": mono

= 观察与几何
对应讲义 C4；提纲：Q33、Q44；Q4 的向量运算见 C5。

== 相机与观察

=== 相机参数：六个自由度
- 相机由*位置*与*朝向*确定，各 3 个自由度，合计 6 个自由度 (p3)。
- *位置*：镜头中心，即投影中心 COP（center of projection）(p3)。
- *朝向*：镜头中心所指的方向，实际用观察方向与上方向（up）两个向量固定 (p3)。
- *焦距*（focal length）：镜头到胶片平面的距离。
- *胶片平面*（film plane）：需给出尺寸（size）,方向（orientation）.

=== OpenGL 默认相机
- 相机固定在对象空间原点，指向 $-z$ 方向，上方向为 $+y$ (p4)。
- 默认视见体（viewing volume）是以原点为中心、边长为 2 的立方体( $-1$ 到 $1$ )。
- 默认正交投影把点沿 $z$ 轴投影到 $z=0$ 平面 (p5)。
- 默认状态下视图矩阵为单位阵，投影矩阵只负责把该立方体映射到规范设备坐标

// === 观察矩阵：世界坐标到相机坐标
// 设相机位置 $e$、参考点 $l$、上方向 $u_p$，构造相机正交基：

// $ n = frac(e - l, norm(e - l)), quad u = frac(u_p times n, norm(u_p times n)), quad v = n times u $

// 则世界坐标到相机坐标的视图矩阵为

// $ V = mat(u_x, u_y, u_z, -u dot e; v_x, v_y, v_z, -v dot e; n_x, n_y, n_z, -n dot e; 0, 0, 0, 1) $

// - 前三行把世界轴投影到相机三轴，第四列的负点积等价于“先平移到相机原点、再旋转到相机朝向” (p9)。
// - 相机空间中 $+x$ 向右、$+y$ 向上、$-z$ 为观察方向，可见点满足 $z < 0$ (p4)。
// - 自检：取 $e=(0,0,0)$、$l=(0,0,-1)$、$u_p=(0,1,0)$，得 $V$ 为单位阵，正是默认相机 (p4)。

== 投影

=== 投影矩阵的作用
- OpenGL 用投影矩阵（projection matrix）完成投影，它把视见体映射为规范立方体，使裁剪与视口变换不必关心具体的 $l,r,b,t,n,f$ (p6, p9)。
- 变换函数是增量式的：先 #mono[glMatrixMode(GL_PROJECTION)]，再 #mono[glLoadIdentity()] 置为单位阵，之后每次调用都与当前矩阵相乘 (p6)。
- 默认调用 #mono[glOrtho(-1,1,-1,1,-1,1)] 即回到边长为 2 的立方体视见体 (p6)。

=== 正交投影
- #mono[glOrtho(l, r, b, t, n, f)]：视见体为轴对齐长方体，近面左下角 $(l,b,n)$，远面右上角 $(r,t,f)$ (p7–p8)。
- #mono[near]、#mono[far] 是从相机量起的正距离，不是 $z$ 坐标；相机空间中近平面为 $z=-n$、远平面为 $z=-f$ (p7–p8)。
- 二维图形的所有顶点落在 $z=0$ 平面，可用 #mono[gluOrtho2D(l,r,b,t)]，此时视见体退化为裁剪窗口（clipping window）(p7)。

=== 透视投影
- #mono[glFrustum(l, r, b, t, n, f)]：视见体为视锥台（frustum），顶点在 COP，近平面 $z=-n$、远平面 $z=-f$ (p8)。
- 例：#mono[glFrustum(-0.5, 1, -0.5, 1, 1, 20)]，近面不对称，右侧比左侧宽 (p8)。
- 对称视锥常用 #mono[gluPerspective(fovy, aspect, n, f)]，其中 $theta$ 为垂直视场角（fovy，单位为度），$"aspect"$ 为宽高比：

$ t = n tan(frac(theta, 2)), quad r = t dot "aspect", quad l = -r, quad b = -t $


- 参数含义：#mono[fovy] 控制垂直方向张角，#mono[aspect] 必须与视口宽高比一致，#mono[near]、#mono[far] 决定深度映射区间 (p8, p23)。
- 第四行为 $(0,0,-1,0)$，故 $w_c = -z_"eye"$：离相机越远 $w$ 越大，投影后物体越小 (p8)。

=== 透视除法与 NDC
- 投影输出齐次裁剪坐标 $(x_c, y_c, z_c, w_c)$，再做透视除法（perspective division）(p9)：

$ x_"ndc" = frac(x_c, w_c), quad y_"ndc" = frac(y_c, w_c), quad z_"ndc" = frac(z_c, w_c) $

- 结果是规范化设备坐标（normalized device coordinates，NDC），三个分量都落在 $-1$ 与 $1$ 之间 (p9)。
- 正交投影 $w_c=1$，除法不改变坐标；透视投影 $w_c$ 随深度变化，这正是“近大远小”的来源 (p6, p9)。

=== 正交与透视对比
#table(
  columns: (auto, auto, auto),
  align: (left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [项目], [正交投影], [透视投影],
  table.hline(stroke: 0.5pt),
  [视见体], [长方体], [视锥台，顶点在 COP],
  [投影线], [平行，沿 $-z$], [汇聚于 COP],
  [矩阵第四行], [$(0,0,0,1)$], [$(0,0,-1,0)$],
  [齐次 $w$], [恒为 1], [$-z_"eye"$],
  [成像尺寸], [与距离无关], [与距离成反比],
  [典型用途], [工程图、二维 UI], [真实感场景],
  table.hline(stroke: 0.5pt),
)



== 坐标变换链

=== 五个阶段
#table(
  columns: (auto, auto, auto, auto),
  align: (left, left, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [步骤], [输入空间], [变换], [输出空间],
  table.hline(stroke: 0.5pt),
  [1], [对象坐标], [$M_"model"$], [世界坐标],
  [2], [世界坐标], [$V$], [相机坐标],
  [3], [相机坐标], [$P$], [裁剪坐标],
  [4], [裁剪坐标], [除以 $w$], [NDC],
  [5], [NDC], [视口变换], [窗口坐标],
  table.hline(stroke: 0.5pt),
)

- 模型矩阵 $M_"model"$ 把对象从自身坐标系放入世界，含平移、旋转、缩放 (p9)。
- 视图矩阵 $V$ 把世界坐标换到相机坐标；二者常合称模型视图矩阵（modelview matrix）$V M_"model"$ (p9)。
- 投影矩阵 $P$ 把相机坐标送到裁剪坐标（clip coordinates）(p9)。
- 透视除法把裁剪坐标变成 NDC，视口变换把 NDC 变成屏幕像素坐标 (p9)。
- 整条链可写成 $p_"clip" = P V M_"model" p_"obj"$；这些中间坐标是 OpenGL 的内部表示，应用程序通常看不到 (p9)。



== 直线与参数形式

- 参数形式 $P(a) = P_0 + a d$ 表示过 $P_0$、沿方向 $d$ 的直线；$a >= 0$ 为射线，$0 <= a <= 1$ 为线段 $P(a) = a R + (1-a) Q$ 参数式最一般、最稳定，可直接推广到曲线与曲面 (p51)。

