#import "prem.typ": mono
= 更多内容:二维观察与 OpenGL 交互<label:c18>
== OpenGL 二维观察

=== 三个步骤

+ 切到投影矩阵堆栈并置单位矩阵：#mono[glMatrixMode] (#mono[GL_PROJECTION])、#mono[glLoadIdentity] ()。缺省当前矩阵是 modelview，漏掉第一步会把投影乘进模型视图 (p4)。
+ 指定裁剪窗口（世界坐标矩形）：#mono[gluOrtho2D] (xwmin, xwmax, ywmin, ywmax)，依次为左、右、下、上边界，默认两轴均为 $-1$ 到 $1$ (p5)；三维版 #mono[glOrtho] 多两个近远平面参数，二维时取 $-1, 1$。
+ 指定视区（屏幕像素矩形）：#mono[glViewport] (xvmin, yvmin, vpWidth, vpHeight)，左下角为像素坐标且原点在窗口左下，默认与窗口重合 (p6)。

*裁剪窗口* 决定世界里留下哪一块，在裁剪阶段起作用；*视区* 决定这些内容画到哪些像素上，只改缩放、不改裁剪结果 (p5–6)。

=== 窗口到视区的映射

世界点 $(x_w, y_w)$ 先被裁剪窗口线性归一到 $[0, 1]$（规范化设备坐标），再放大到视区像素：

$ x_v = x_("vmin") + (x_w - x_("wmin")) frac("vpW", x_("wmax") - x_("wmin")) ; y_v = y_("vmin") + (y_w - y_("wmin")) frac("vpH", y_("wmax") - y_("wmin")). $

两方向独立缩放，这正是长宽比变化的来源；要让圆仍是圆，须满足 $frac(x_("wmax") - x_("wmin"), y_("wmax") - y_("wmin")) = frac("vpW", "vpH")$。

- 比例不匹配时 $x$、$y$ 缩放因子不同，正方形被拉成长方形 (p8–9)。
- 凑比例两条路：改裁剪窗口去凑视区（画面完整、留白），或改视区去凑裁剪窗口（填满窗口、裁掉部分世界）(p8–9)。
- 像素原点在左下，与视区参数、鼠标回调一致；图像格式多为左上原点，读像素时要翻转 $y$。

== 窗口事件与菜单

=== reshape 回调

拖角点改变窗口尺寸后 GL 不会自动维持比例，必须重设投影或视区 (p8–9)。

- 注册 #mono[glutReshapeFunc] (myreshape)，原型 #mono[void myreshape(int w, int h)]，参数为新窗口的像素宽高；回调结束时 GLUT 自动投递重绘事件，无须手动 #mono[glutPostRedisplay] () (p10)。
- 窗口首次打开也会调用一次，故此处正是放投影与视区设置（“照相机函数”）的地方：先 #mono[glViewport] (0, 0, w, h)，再按 $w / h$ 重算 #mono[gluPerspective] 或 #mono[glOrtho] 的边界 (p10)。

=== 弹出式菜单

GLUT 只提供菜单等少数构件，滑动条与输入框归各平台工具包，跨平台性差 (p11)。三步 (p12)：

+ 定义条目：#mono[glutCreateMenu] (mymenu) 返回菜单 id，再用 #mono[glutAddMenuEntry] ("clear screen", 1) 逐条加“文字 + 整型标识符”。
+ 定义行为：回调 #mono[void mymenu(int id)]，按 id 分派动作。
+ 挂到鼠标键：#mono[glutAttachMenu] (#mono[GLUT_RIGHT_BUTTON])，此后右键弹出 (p13)。

- 条目 id 由程序员指定，回调只收到条目 id；菜单 id 在创建时返回，用于挂接与子菜单 (p13–14)。
- 子菜单：#mono[glutAddSubMenu] (name, submenu_id) 把另一个菜单的 id 作为父菜单中的一项 (p14)。
- 菜单在初始化阶段建好，事件循环 #mono[glutMainLoop] () 只负责把事件分派给已注册回调 (p10, p14)。

== 拾取

给定鼠标的二维位置反查三维对象。流水线是前向的（世界 → 屏幕），屏幕到世界没有逆映射，三种方法都在绕这个困难 (p15–16)。

#table(
  columns: (auto, 1fr, 1fr),
  align: (left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [方法], [依据], [代价与适用],
  table.hline(stroke: 0.5pt),
  [选择模式 + 拾取矩阵], [重绘一遍，只留光标附近视景体内的图元，产出命中记录 (p17, p23–24)], [最通用也最慢；能处理遮挡与深度，GL 内建],
  [屏幕矩形划分], [判断光标落在哪个屏幕矩形区域 (p18, p25)], [零开销、最简单；只适合工具栏与画布这类规则布局],
  [颜色编码缓冲], [每个对象画成唯一颜色，读回光标处像素 (p19, p26–27)], [极快、无需几何判断；颜色数受限，须关光照纹理],
  table.hline(stroke: 0.5pt),
)

=== 方法一：选择模式与拾取矩阵

#mono[glRenderMode] (mode) 有三种输出模式 (p20–21)：#mono[GL_RENDER] 正常写帧缓冲，为缺省；#mono[GL_FEEDBACK] 只返回被绘制的图元列表；#mono[GL_SELECTION] 让视景体内每个图元产生一条命中记录，压入名称栈待查。

- #mono[glSelectBuffer] (size, buffer)：指定命中记录写入的 #mono[GLuint] 数组及容量；#mono[glInitNames] () 清空名称栈（压入空名）。
- #mono[glLoadName] (id)：替换栈顶名字，即“当前图元叫 id”。
- #mono[glPushName] (id) 与 #mono[glPopName] ()：压栈弹栈，用于层次结构（对象 id 外层、部件 id 内层），命中记录带整条名字路径。

使用步骤 (p23)：

+ 初始化名称缓冲 #mono[glSelectBuffer]，鼠标按下时进入选择模式 #mono[glRenderMode] (#mono[GL_SELECTION])。
+ 用 #mono[gluPickMatrix] 改投影，把视景体裁到光标附近的小方框。
+ 带用户 id 重绘场景（每个对象用 #mono[glLoadName] 包住）。
+ 退出选择模式 #mono[glRenderMode] (#mono[GL_RENDER])，返回值即*命中个数*。
+ 解析命中记录：每条为「名字个数、最小深度、最大深度、名字…」，深度归一化到 $[0, 1]$，越小越近。

直接进选择模式无效：它对*整个*视景体判命中，光标在任何位置都会命中所有图元 (p24)。#mono[gluPickMatrix] (x, y, w, h, viewport) 以光标为中心、$w times h$ 像素为窗口构造额外投影，只让光标附近的对象落进新视景体；它必须紧接 #mono[glLoadIdentity] () 之后、#mono[gluPerspective] 或 #mono[glOrtho] 之前调用，viewport 取自 #mono[glGetIntegerv] (#mono[GL_VIEWPORT], vp) (p24)。

=== 方法二：屏幕矩形划分

画图与 CAD 程序本来就把屏幕切成工具区、菜单区、绘图区 (p25)：记录各功能区的像素矩形（或直接用控件布局），鼠标事件只做点与矩形的包含判断定位区域；在绘图区内再按上节映射公式求逆，换回世界坐标。与物体形状无关，画布内的对象仍得靠别的方法，布局自由时区域会重叠。

=== 方法三：颜色编码缓冲区

+ 给每个可拾取对象唯一颜色（颜色索引模式最省，$2^8$ 即 256 个对象）(p26)。
+ 关光照、纹理、混合、抖动，把场景以“id 色”渲染到*后缓冲*，屏幕上看不到 (p26)。
+ 用 #mono[glReadPixels] (x, y, 1, 1, #mono[GL_RGBA], #mono[GL_UNSIGNED_BYTE], pixel) 读光标处一个像素，颜色反查表得到 id (p27)。

- 判定“最前面的片元”，天然处理遮挡，等价于一次 $z$ 缓冲消隐（见 C19）。
- 坐标要换算成视区像素并翻转 $y$，窗口缩放后须重算映射；颜色精度有限，对象多时需分层编码或退回选择模式。

== 阴影

=== 阴影的组成

先判三者位置关系 (p30)：视点与光源都可见 → 无阴影；视点可见而光源不可见 → 处于阴影；对一部分光源可见、另一部分不可见 → 半影。

- 观察方向与光源方向重合时看不到阴影，可跳过阴影测试；方向不一致或光源多而复杂时必须处理 (p30)。
- *本影*（umbra）：任何光线都照不到，全黑、轮廓分明；含*自身阴影*（self-shadow，背光面）与*投射阴影*（cast shadow，挡住别人的光）(p31)。
- *半影*（penumbra）：只挡住面光源的一部分，仍收到部分光线，位于本影周围，半明半暗；点光源只有本影，有限距离的分布（面）光源兼有两者 (p31–32)。
- 阴影计算相当于*两次消隐*：对每个光源一次，再对视点一次；对光源的那次与视点无关，换视点可复用 (p32)。

=== 投影阴影原理

把物体沿光线压到承影面上得到投影图，凡投影图覆盖的片元判为阴影（平面投影阴影与阴影贴图的基础）。设光源 $L$、物点 $P$、承影面 $n dot X + d = 0$，射线 $L + t (P - L)$ 与平面相交：

$ t = -frac(n dot L + d, n dot (P - L)) ; P' = L + t (P - L). $

- 分母 $n dot (P - L) = 0$ 时射线平行于平面，无投影；点光源给出边缘清晰的一次投影，面光源需对光源上多点分别投影再取并，边缘才出现半影过渡 (p31–32)。
- 实现：先从光源视角渲染并记下每方向最近深度（阴影图），绘制时把片元变换到光源空间比深度，更大者即在阴影中；这一步就是“对光源消隐”，可跨视点复用 (p32)。

== OpenGL 光照

=== 四个环节

1. 启用明暗处理并选光照模型；2. 每顶点指定法向；3. 指定材质；4. 指定光源 (p34)。

- #mono[glEnable] (#mono[GL_LIGHTING]) 打开光照；此后 #mono[glColor] () 的顶点色被*忽略*，颜色由光源与材质共同算出；光源还要逐盏 #mono[glEnable] (#mono[GL_LIGHTi])，$i = 0, 1, ...$ (p35, p48)。
- 法向：#mono[glNormal3f] (nx, ny, nz)，须为单位向量；有缩放时开 #mono[glEnable] (#mono[GL_NORMALIZE]) 让 GL 重新归一化 (p34)。插值方式 #mono[GL_FLAT] 与 #mono[GL_SMOOTH] 见 C8。

=== 光源参数

- #mono[glLightfv] (light, pname, param)：param 为数组指针，用于颜色、位置、方向 (p38)。
- #mono[glLightf] (light, pname, param)：param 为单个浮点数，用于指数、角度、衰减系数 (p40)。
- light 取 #mono[GL_LIGHT0] 到 #mono[GL_LIGHT7]，至少 8 盏，灯越多越慢 (p39, p47)。

#table(
  columns: (auto, auto, auto, 1fr),
  align: (left, center, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [参数], [函数], [默认值], [含义],
  table.hline(stroke: 0.5pt),
  [#mono[GL_AMBIENT]], [fv], [$(0,0,0,1)$], [光源的环境光分量 (p39)],
  [#mono[GL_DIFFUSE]], [fv], [$(1,1,1,1)$], [漫反射分量，决定光源主色 (p39)],
  [#mono[GL_SPECULAR]], [fv], [$(1,1,1,1)$], [镜面高光颜色 (p39)],
  [#mono[GL_POSITION]], [fv], [$(0,0,1,0)$], [齐次位置，$w$ 决定光源类型 (p43)],
  [#mono[GL_SPOT_DIRECTION]], [fv], [$(0,0,-1)$], [聚光轴线方向 (p46)],
  [#mono[GL_SPOT_EXPONENT]], [f], [$0$], [聚光指数，越大越集中于轴心 (p46)],
  [#mono[GL_SPOT_CUTOFF]], [f], [$180$], [半顶角（度），180 即关闭聚光 (p45)],
  [#mono[GL_CONSTANT_ATTENUATION]], [f], [$1$], [$k_c$，常数衰减 (p44)],
  [#mono[GL_LINEAR_ATTENUATION]], [f], [$0$], [$k_l$，线性衰减 (p44)],
  [#mono[GL_QUADRATIC_ATTENUATION]], [f], [$0$], [$k_q$，二次衰减 (p44)],
  table.hline(stroke: 0.5pt),
)

*位置与类型。* 齐次 $(x, y, z, w)$：$w = 0$ 为*定向光源*（directional，如太阳，平行光、无穷远），$w != 0$ 为*定位光源*（positional，如台灯，自一点发散）(p43)。*衰减* 只作用于定位光源 (p44)：

$ f = frac(1, k_c + k_l d + k_q d^2), $

$d$ 为光源到顶点距离，例：$k_c = 2.0$、$k_l = 1.0$、$k_q = 0.5$ (p44)。

*聚光灯。* 属定位光源，位置与方向都要给 (p45–46)：

+ 位置 #mono[glLightfv] (#mono[GL_LIGHT0], #mono[GL_POSITION], pos)，$w != 0$。
+ 方向 #mono[glLightfv] (#mono[GL_LIGHT0], #mono[GL_SPOT_DIRECTION], dir)，默认 $(0, 0, -1)$。
+ 截止角 #mono[glLightf] (#mono[GL_LIGHT0], #mono[GL_SPOT_CUTOFF], 45.0)，取 $[0, 90]$ 度，默认 180 时不是聚光。
+ 聚光指数 #mono[glLightf] (#mono[GL_LIGHT1], #mono[GL_SPOT_EXPONENT], 5.0)，越大光锥边缘越暗、聚焦越强。

=== 材质参数

开光照后顶点色不再来自 #mono[glColor]，而取决于光源颜色、材质属性、光照模型 (p60–61)；材质五属性为环境色、漫反射色、镜面反射色、光洁度、发射光色，由 #mono[glMaterialfv] (face, pname, param) 设置，face 取 #mono[GL_FRONT]、#mono[GL_BACK]、#mono[GL_FRONT_AND_BACK] (p61–63)。

#table(
  columns: (auto, auto, 1fr),
  align: (left, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [参数], [默认值], [说明],
  table.hline(stroke: 0.5pt),
  [#mono[GL_AMBIENT]], [$(0.2,0.2,0.2,1)$], [环境光反射率 (p64)],
  [#mono[GL_DIFFUSE]], [$(0.8,0.8,0.8,1)$], [漫反射率，决定物体本色 (p64)],
  [#mono[GL_SPECULAR]], [$(0,0,0,1)$], [镜面反射率，默认无高光 (p64)],
  [#mono[GL_EMISSION]], [$(0,0,0,1)$], [自发光，像发微光但不照亮别人 (p65)],
  [#mono[GL_SHININESS]], [$0$], [光洁度 $[0, 128]$，越大高光越尖越小 (p64)],
  [#mono[GL_AMBIENT_AND_DIFFUSE]], [—], [一次设两项的快捷写法 (p64)],
  table.hline(stroke: 0.5pt),
)

- 高光要“亮而小”，须同时把 #mono[GL_SPECULAR] 设亮并提高 #mono[GL_SHININESS]；shininess 为 0 时高光摊成一片 (p64)。
- #mono[GL_EMISSION] 只是自发光项，不照亮其他物体；要当灯用须在同一位置放真光源 (p65)。
- 双面光照下正反面各用自己材质；不设 #mono[GL_BACK] 时背面沿用默认材质而发黑，可用 #mono[GL_FRONT_AND_BACK] 一次设两面 (p56, p64)。

=== 光照模型参数

#mono[glLightModelfv] (pname, param) 取数组，#mono[glLightModeli] (pname, param) 取整型或布尔 (p51–52, p54)，共四项 (p36, p51)：

#table(
  columns: (auto, auto, 1fr),
  align: (left, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [参数], [默认], [作用],
  table.hline(stroke: 0.5pt),
  [#mono[GL_LIGHT_MODEL_AMBIENT]], [$(0.2,0.2,0.2,1)$], [全局环境光；无光源也能看见物体 (p53)],
  [#mono[GL_LIGHT_MODEL_LOCAL_VIEWER]], [#mono[GL_FALSE]], [TRUE：视点在眼点，逐顶点算视向量，高光更真实更慢；FALSE：视点无穷远 (p55, p57)],
  [#mono[GL_LIGHT_MODEL_TWO_SIDE]], [#mono[GL_FALSE]], [TRUE：正反面独立光照，背面法向取反 (p56)],
  [#mono[GL_LIGHT_MODEL_COLOR_CONTROL]], [#mono[GL_SINGLE_COLOR]], [镜面项是否与漫反射、环境光分开计算 (p58)],
  table.hline(stroke: 0.5pt),
)

- 无穷远视点假设下，任何顶点到视点的方向都是同一常数，镜面项用固定方向算；置 #mono[GL_TRUE] 后逐顶点算真实视向量，高光位置才随视点移动 (p55)。
- 颜色控制置 #mono[GL_SEPARATE_SPECULAR_COLOR] 时镜面项单独相加、纹理映射后叠加，高光不被纹理调制 (p58)。

=== 光源位置随谁移动

#mono[GL_POSITION] 在被调用的*那一刻*由当前 modelview 变换并存为眼坐标，故设置顺序决定行为 (p50)：

- 光源固定在世界某点：先用 #mono[gluLookAt] 设相机，再设位置。
- 光源绕静止物体转：设位置前对 modelview 施加旋转，每帧重设。
- 光源随视点移动（头灯）：位置设在相机变换之前，或每次相机变换后重设。

=== 完整初始化顺序

+ 窗口与上下文：#mono[glutInit]、#mono[glutInitDisplayMode]（#mono[GLUT_DOUBLE]、#mono[GLUT_RGB]、#mono[GLUT_DEPTH]）、#mono[glutCreateWindow]。
+ 注册回调：#mono[glutDisplayFunc]、#mono[glutReshapeFunc]、#mono[glutMouseFunc]，以及菜单的 #mono[glutCreateMenu] 与 #mono[glutAttachMenu] (p10–14)。
+ 首次投影：#mono[glViewport] (0, 0, w, h) → #mono[glMatrixMode] (#mono[GL_PROJECTION]) → #mono[glLoadIdentity] () → #mono[gluPerspective] 或 #mono[gluOrtho2D] (p3–6)。
+ 切回模型视图：#mono[glMatrixMode] (#mono[GL_MODELVIEW])、#mono[glLoadIdentity] ()、#mono[gluLookAt]；必须在设光源位置之前 (p4, p50)。
+ 开光并设光源：#mono[glEnable] (#mono[GL_LIGHTING]) 与 #mono[glEnable] (#mono[GL_LIGHT0])，#mono[glLightfv] 设三色与 #mono[GL_POSITION]，按需 #mono[glLightf] 设 #mono[GL_SPOT_CUTOFF] 与三个衰减系数 (p42–48)。
+ 设光照模型与材质：#mono[glLightModelfv] (#mono[GL_LIGHT_MODEL_AMBIENT], ...)、#mono[glLightModeli] (#mono[GL_LIGHT_MODEL_TWO_SIDE], ...)，再 #mono[glMaterialfv] 设 #mono[GL_FRONT_AND_BACK] 的 #mono[GL_AMBIENT_AND_DIFFUSE]、#mono[GL_SPECULAR]、#mono[GL_SHININESS] (p52–56, p64)。
+ 其他状态与绘制：#mono[glEnable] (#mono[GL_NORMALIZE])（有缩放时）、#mono[glShadeModel] (#mono[GL_SMOOTH])、#mono[glEnable] (#mono[GL_DEPTH_TEST])（见 C19）；每顶点先 #mono[glNormal3f] 再 #mono[glVertex3f]，不再调 #mono[glColor]，最后进入 #mono[glutMainLoop] ()。

== 易错点

#table(
  columns: (1fr, 1fr),
  align: (left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [易错点], [正确说法],
  table.hline(stroke: 0.5pt),
  [只调 #mono[glViewport] 不调投影], [画面被拉伸；视区只改像素映射 (p5–8)],
  [在 modelview 栈上设 #mono[gluOrtho2D]], [先切 #mono[GL_PROJECTION]，否则投影乘进模型视图 (p4)],
  [选择模式不改视景体], [所有对象全部命中，必须配 #mono[gluPickMatrix] (p24)],
  [光源位置在 #mono[gluLookAt] 之前设], [被记成当时的眼坐标，光源随相机跑 (p50)],
  [给定向光配衰减], [$w = 0$ 的定向光源没有衰减 (p43–44)],
  [把 #mono[GL_EMISSION] 当光源], [自发光不照亮别人，要另放真光源 (p65)],
  [开光照后仍用 #mono[glColor]], [颜色被忽略，改用 #mono[glMaterial] 系列 (p35, p60)],
  table.hline(stroke: 0.5pt),
)

== 提纲题速答

*Q27 OpenGL 光照的使用步骤与参数。* 四步：启用 #mono[GL_LIGHTING] 并选光照模型、给单位法向、设材质、设光源；光源还需逐盏 #mono[glEnable] (#mono[GL_LIGHTi])。光源属性用 #mono[glLightfv]（数组：三色、位置、聚光方向）与 #mono[glLightf]（标量：聚光指数、截止角、三个衰减系数）；位置的 $w$ 定定向光（$w = 0$，无衰减）或定位光（$w != 0$，按 $k_c + k_l d + k_q d^2$ 的倒数衰减），聚光另需截止角 $[0, 90]$ 与轴向。材质由 #mono[glMaterialfv] 设五种属性；光照模型由 #mono[glLightModelfv] 与 #mono[glLightModeli] 设全局环境光、局部视点、双面光照、镜面颜色分离。位置须在相机变换之后设，否则光源随视点移动；开光照后 #mono[glColor] 失效 (p34–36, p39–58, p64–65)。

== OpenGL 中的反走样<aliasing>

=== 打开图元反走样与混合

+ 对需要平滑的图元调用 #mono[glEnable]：点用 #mono[GL_POINT_SMOOTH]，线用 #mono[GL_LINE_SMOOTH]，多边形用 #mono[GL_POLYGON_SMOOTH] (p17)。
+ 打开颜色混合：#mono[glEnable(GL_BLEND)] (p17)。
+ 指定混合函数：#mono[glBlendFunc(GL_SRC_ALPHA, GL_ONE_MINUS_SRC_ALPHA)] (p17)。

光栅化按覆盖率给片元算出 alpha（$A_s$），混合阶段再用它把图元颜色与背景按比例合成，覆盖率就变成灰度过渡 (p17–18)。

=== 混合方程

已知源像素（当前要画的图元）颜色 $(S_r, S_g, S_b, S_a)$、目标像素（帧缓存中已有）颜色 $(D_r, D_g, D_b, D_a)$，混合结果为四个分量各自独立计算 (p18)：

$ (R_S S_r + R_D D_r, G_S S_g + G_D D_g, B_S S_b + B_D D_b, A_S S_a + A_D D_a). $

取 $S_f = S_a$、$D_f = 1 - S_a$ 时即最常用的 alpha 混合：

$ C = S_a S + (1 - S_a) D. $

一般形式为 $C = S_f S + D_f D$，两个因子由 #mono[glBlendFunc] 的实参决定 (p19)。

#table(
  columns: (auto, auto, auto),
  align: (left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [常量], [RGB 混合因子], [Alpha 混合因子],
  table.hline(stroke: 0.5pt),
  [#mono[GL_ZERO]], [$(0, 0, 0)$], [$0$],
  [#mono[GL_ONE]], [$(1, 1, 1)$], [$1$],
  [#mono[GL_SRC_ALPHA]], [$(A_s, A_s, A_s)$], [$A_s$],
  [#mono[GL_ONE_MINUS_SRC_ALPHA]], [$(1, 1, 1) - (A_s, A_s, A_s)$], [$1 - A_s$],
  [#mono[GL_DST_ALPHA]], [$(A_d, A_d, A_d)$], [$A_d$],
  [#mono[GL_ONE_MINUS_DST_ALPHA]], [$(1, 1, 1) - (A_d, A_d, A_d)$], [$1 - A_d$],
  table.hline(stroke: 0.5pt),
)

- 源因子 $S_f$ 乘源颜色、目标因子 $D_f$ 乘帧缓存颜色，两者相加写回帧缓存 (p18–19)。
- 反走样取这两个因子：边缘处 $A_s$ 小，图元颜色淡、背景透出，即抗锯齿过渡 (p17–19)。
- 混合依赖目标像素已有颜色，绘制顺序会影响结果；深度测试与混合同开时应先画不透明物体 (p18)。

== 编写绘图函数应注意的问题

=== display 回调的固定结构

+ 清屏：#mono[glClear(GL_COLOR_BUFFER_BIT | GL_DEPTH_BUFFER_BIT)]，同时清颜色与深度 (p20)。
+ 绘图：用 #mono[glBegin] / #mono[glEnd] 包住顶点序列 (p20)。
+ 送显：单缓存调 #mono[glFlush]，双缓存调 #mono[glutSwapBuffers] (p20–21)。

=== 单缓存与双缓存

- *单缓存*（single buffering）：绘图直接写屏，函数末尾必须调用 #mono[glFlush] 强制把缓冲内容送出；不能在绘图函数里交换缓存 (p21)。
- *双缓存*（double buffering）：后台缓冲画完，用一次 #mono[glutSwapBuffers] 与前台的显示缓冲互换；必须且只能在绘图函数中交换一次 (p21)。
- 交换两次：第一次交换后继续画的内容进入另一块缓冲，第二次交换把它顶上来，前一段图形被覆盖，屏上只剩后半 (p23)。
- 单缓存却调用 #mono[glutSwapBuffers]：没有可交换的后台缓冲，交换缓存出错，画面不更新 (p22)。

=== glBegin / glEnd 不能嵌套

- #mono[glBegin] 与 #mono[glEnd] 必须成对且不能嵌套；内层 #mono[glEnd] 会提前结束外层图元，其后的顶点被丢弃或解释错 (p21, p24)。
- #mono[glBegin] 的实参（#mono[GL_POINTS]、#mono[GL_LINES]、#mono[GL_TRIANGLES]）决定这一段顶点如何被组装，一段内只能用一种图元 (p20, p24)。

#table(
  columns: (1fr, 1fr, 1fr),
  align: (left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [错误写法], [现象], [正确做法],
  table.hline(stroke: 0.5pt),
  [单缓存结尾调用 #mono[glutSwapBuffers]], [交换缓存出错，画面不刷新 (p22)], [改调 #mono[glFlush] (p21)],
  [双缓存中调用两次 #mono[glutSwapBuffers]], [前半段图形被覆盖 (p23)], [全程只交换一次 (p21)],
  [#mono[glBegin] 内再 #mono[glBegin]], [内层 #mono[glEnd] 提前结束外层 (p24)], [拆成两段并列的 #mono[glBegin]/#mono[glEnd] (p20)],
  table.hline(stroke: 0.5pt),
)

=== 与像素几何相关的坐标约定

本讲幻灯片只讨论绘图函数的结构与缓存，不涉及像素几何。像素中心与半整数坐标（画线用 $x + 0.5$、$y + 0.5$ 才落在像素中心）、相邻多边形共享边被光栅化两次导致半透明下颜色加深、图像坐标原点在左上而 OpenGL 窗口坐标原点在左下，这些属于扫描转换与图元生成的约定，见 C8、C9。

== 技术对比

#table(
  columns: (auto, 1fr, 1fr, 1fr),
  align: (left, left, left, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [方法], [原理], [质量与代价], [适用],
  table.hline(stroke: 0.5pt),
  [提高分辨率], [加密采样点，用更多像素逼近连续图形], [阶梯程度与分辨率成反比，代价按面积增长], [硬件允许时的兜底手段 (p6)],
  [简单过取样], [$2 times 2$ 子像素扫描转换后算术平均], [灰度级少、边缘仍见台阶，代价 $4$ 倍], [实现最快，教学与低端场合 (p7)],
  [重叠过取样], [采本像素及邻域像素的子样本], [过渡更平滑，代价约为简单过取样的 $9$ 倍], [对边缘质量要求高的静态图 (p8)],
  [加权模板过取样], [按 $3 times 3$ 权模板对子样本加权平均], [中心权重合理、质量好，需归一化与模板卷积], [最常用的过取样实现 (p9)],
  [简单区域取样], [按直线与像素的重叠面积定灰度], [灰度连续、无子像素缓冲，面积计算复杂], [直线、多边形等可求交的图元 (p10–12)],
  [加权区域取样], [用盒式/圆锥/高斯滤波函数加权覆盖区域], [边缘最平滑，滤波器设计与积分代价高], [高质量渲染、光栅化硬件 (p13–16)],
  [OpenGL 混合], [覆盖率写入 alpha，按混合因子与背景合成], [质量取决于图元 smooth 与 alpha 精度，几乎无额外存储], [交互式图形的实时反走样 (p17–19)],
  table.hline(stroke: 0.5pt),
)
