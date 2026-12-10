#import "prem.typ": mono

= OpenGL 编程
书本P40.我认为这一章非常不重要.

// == 状态机与绘制流程

// === 状态机模型

// - OpenGL 本质是一个 *状态机*（state machine）：每个属性都是一个状态变量，一旦设定就持续生效，直到被再次修改；同一段顶点流在不同状态下画出不同结果 (p36)。
// - 状态分两类：开关型用 #mono[glEnable] / #mono[glDisable]（如 #mono[GL_LINE_STIPPLE]、#mono[GL_CULL_FACE]）；取值型用专用函数（#mono[glPointSize]、#mono[glLineWidth]、#mono[glColor3f]、#mono[glPolygonMode]）(p16, p19)。
// - 状态查询用 #mono[glGetBooleanv]、#mono[glGetIntegerv]、#mono[glGetFloatv]、#mono[glGetDoublev]，按参数名取回当前值；#mono[glIsEnabled] 判断某个开关是否打开 (p41)。
// - 状态是全局且跨帧保留的，这是最常见的错误来源：上一图元设过的线宽、颜色、虚线开关会残留到后续绘制，切换图元前必须显式重设 (p16–17)。

// === 绘制流程

// - 绘图四步：建立景物模型 → 放置模型并设视点 → 计算颜色、光照与纹理 → 光栅化为屏幕像素 (p37)。
// - 流水线：应用调用 OpenGL API → 命令缓冲区 → 变换与光照 → 光栅化 → 帧缓存 (p36)。
// - 两种提交方式：*立即模式*（immediate mode）顶点命令即时进入流水线；*显示列表*（display list）把命令序列存下来反复调用，即保留模式 (p40)。
// - 命令必须成对：#mono[glBegin(mode)] 与 #mono[glEnd()] 之间只能放顶点、颜色、法向一类命令，不能嵌套、不能交叉；图元类型由 #mono[glBegin] 的参数给定 (p13, p20)。
// - #mono[glFlush()] 强制已发出的命令立即执行，而不是留在缓冲区里等待 (p13, p17)。
// - 函数命名格式 #mono[glVertex3f(x,y,z)]、#mono[glVertex3fv(p)]：库前缀 + 功能名 + 分量个数 + 参数类型 + 数组标志 #mono[v] (p42–43)。

// #table(
//   columns: (auto, auto, auto),
//   column-gutter: 1em,
//   align: (left, center, left),
//   stroke: none,
//   table.hline(stroke: 0.5pt),
//   [GL 类型], [对应 C 类型], [字面值后缀],
//   table.hline(stroke: 0.5pt),
//   [#mono[GLfloat]], [#mono[float]（32 位）], [#mono[F]],
//   [#mono[GLdouble]], [#mono[double]（64 位）], [#mono[D]],
//   [#mono[GLint]], [#mono[long]（32 位）], [#mono[L]],
//   [#mono[GLushort]], [#mono[unsigned short]（16 位）], [#mono[Us]],
//   [#mono[GLenum]], [#mono[unsigned long]（32 位）], [#mono[Ui]],
//   table.hline(stroke: 0.5pt),
// )

// == 图元

// === 组成与顶点

// - 组成关系：点的线性排列成线段，线段围成多边形，多边形在三维空间围成多面体，因此点是最基本图元 (p11)。
// - 顶点用三维坐标 $(x,y,z)$ 或齐次坐标 $(x,y,z,w)$ 表示；#mono[glVertex2f] 只给两个分量时，缺省 $z = 0$、$w = 1$ (p12–13)。
// - 点默认画成一个像素；#mono[glPointSize(size)] 改变点大小，#mono[size] 必须大于 0，默认 1.0，单位为像素，具体实现有上限，超过上限后不再增大 (p12)。

// === 线段

// - #mono[GL_LINES]：每两个顶点指定一条独立线段；顶点数为奇数时最后一个被忽略 (p14, p20)。
// - #mono[GL_LINE_STRIP]：首尾相接的折线，第一个顶点之后的每个顶点把线条延伸一段，最终不闭合 (p14, p20)。
// - #mono[GL_LINE_LOOP]：与 #mono[GL_LINE_STRIP] 相同，但最后一条线段由最后一个顶点连回第一个顶点，形成闭合轮廓 (p14, p20)。

// === 多边形

// - #mono[GL_POLYGON]：按顶点定义顺序依次连接并自动闭合，只能画凸多边形 (p18, p21)。
// - #mono[GL_TRIANGLES]：每三个顶点构成一个独立三角形，顶点数不是 3 的倍数时多余顶点被忽略 (p18, p20)。
// - #mono[GL_TRIANGLE_STRIP]：前三个顶点定第一个三角形，此后每个顶点与它前面两个顶点组成下一个三角形，内部自动重排顶点顺序以保持绕法一致 (p18, p21)。
// - #mono[GL_TRIANGLE_FAN]：第一个顶点充当公共原点，第三个顶点之后的每个顶点与它的前一个顶点及原点组成三角形 (p18, p21)。
// - #mono[GL_QUADS]：每四个顶点构成一个四边形，非 4 的倍数时多余顶点被忽略；#mono[GL_QUADS_STRIP] 在第一对顶点之后每对顶点定义一个四边形，且该对顶点按指定顺序的逆序使用，以保证绕法一致 (p21)。

// #table(
//   columns: (auto, auto, auto),
//   column-gutter: 1em,
//   align: (left, left, left),
//   stroke: none,
//   table.hline(stroke: 0.5pt),
//   [模式], [顶点组织方式], [顶点数不足时],
//   table.hline(stroke: 0.5pt),
//   [#mono[GL_POINTS]], [每个顶点一个点], [—],
//   [#mono[GL_LINES]], [每 2 个顶点一条线段], [忽略末尾 1 个],
//   [#mono[GL_LINE_STRIP]], [相邻顶点依次连成折线], [—],
//   [#mono[GL_LINE_LOOP]], [折线再首尾闭合], [—],
//   [#mono[GL_TRIANGLES]], [每 3 个顶点一个三角形], [忽略多余 1–2 个],
//   [#mono[GL_TRIANGLE_STRIP]], [每顶点与前两个成三角形], [—],
//   [#mono[GL_TRIANGLE_FAN]], [每顶点与前一个及首顶点成三角形], [—],
//   [#mono[GL_QUADS]], [每 4 个顶点一个四边形], [忽略多余 1–3 个],
//   [#mono[GL_QUADS_STRIP]], [每对顶点一个四边形，逆序取点], [—],
//   [#mono[GL_POLYGON]], [全部顶点顺序连接并闭合], [—],
//   table.hline(stroke: 0.5pt),
// )

// - 合法多边形的三条约束：所有顶点共面、边互不相交、多边形为凸；凸的判据是任意直线进入和离开多边形的次数都不超过一次 (p22)。
// - 非凸多边形先剖分成若干凸多边形（通常是三角形）再绘制；填充时内部边看不出来，但画成线框会露出所有小三角形的边，因此用 *边缘标记* #mono[glEdgeFlag] 区分边界边与内部边 (p22–23)。
// - #mono[glEdgeFlag(GL_TRUE)] 之后的顶点标记为边界线段的起点，#mono[glEdgeFlag(GL_FALSE)] 之后的顶点不产生边界线 (p23)。

// === 几何属性与像素属性

// - *几何属性*（geometric attribute）决定图元覆盖哪些像素：点大小、线宽；改变它们会改变光栅化后片元的范围 (p12, p16)。
// - *像素属性*（raster attribute）不改变覆盖范围，只决定被覆盖的片元取什么颜色或是否绘制：颜色、线型模板、多边形填充模式 (p16, p19)。
// - 这一区分是回答“线宽与线型如何实现”的框架：线宽在光栅化时改变覆盖宽度，线型在光栅化时对覆盖结果做逐像素掩蔽，两者都不改动顶点坐标 (p3, p16)。

// == 属性

// === 颜色

// - #mono[glColor3f(r,g,b)] / #mono[glColor4f(r,g,b,a)]，分量归一化到 $[0,1]$，不用 0–255 的整数写法 (p47)。
// - 颜色是状态；在 #mono[glBegin] 与 #mono[glEnd] 之间逐顶点设置颜色，就得到*顶点颜色*，由光栅器沿图元插值成片元颜色 (p3, p47)。
// - #mono[glShadeModel(GL_SMOOTH)] 为默认值，顶点颜色在图元内部平滑插值（Gouraud 明暗）；#mono[glShadeModel(GL_FLAT)] 整个图元取最后一个顶点的颜色，呈单色块 (p47)。
// - 两种颜色模式：*RGBA 模式*在帧缓存中直接存四个分量；*颜色索引模式*存的是调色板下标，送显示前查表换成 RGB，所以帧缓存最终仍是 RGB 值 (p35, p47)。

// === 线宽与线型

// - #mono[glLineWidth(width)] 设置线宽，单位为像素，默认 1.0，#mono[width] 必须大于 0；实现有宽度上限，超出上限按上限处理；非整数宽度由光栅化取整近似 (p16)。
// - 光栅化时线宽把中心线向两侧扩展成一条带：到中心线距离在 $w/2$ 以内的像素都点亮，宽 $w$ 的线横截面约占 $w$ 个像素；斜线按垂直于走向的方向扩展 (p3, p16)。
// - 画虚线先用 #mono[glEnable(GL_LINE_STIPPLE)] 打开虚线模式，再用 #mono[glLineStipple(factor, pattern)] 设定模板，之后照常画线 (p16–17)。
// - #mono[pattern] 是 16 位二进制模板，从*最低位*开始逐位解释：该位为 1 就用当前颜色画一个像素，为 0 就跳过一个像素不画，即留一个像素空白 (p16)。
// - #mono[factor] 是每个二进制位代表的像素个数，起放大作用：#mono[factor] 为 2 时，遇到 1 连画两个像素，遇到 0 连空两个像素，虚线周期随之放大 2 倍 (p16)。
// - 例：#mono[0xAAAA] 即 1010…1010 交替；#mono[factor] 取 1、2、3 时分别得到 1 实 1 空、2 实 2 空、3 实 3 空 (p16–17)。
// - 典型序列：#mono[glEnable(GL_LINE_STIPPLE); glLineStipple(2, 0xAAAA); glLineWidth(3);] 即得 3 像素宽的 2 实 2 空虚线 (p17)。
// - 三条设置命令须在 #mono[glBegin] 前调用，其间只接受顶点类命令 (p13, p17)。
// - 易错：只调 #mono[glLineStipple] 不开 #mono[GL_LINE_STIPPLE]，画的仍是实线；画完不 #mono[glDisable]，后续线段都继承该模板 (p16–17)。
// - 线宽与线型同时生效时，先按线宽把线扩成带，再按模板沿线方向逐像素掩蔽；实、空按沿线方向累积的像素个数推进，而不是按屏幕水平方向计数 (p16)。

// #block(breakable: false, table(
//   columns: (auto, auto, auto, auto),
//   column-gutter: 1em,
//   align: (left, left, center, left),
//   stroke: none,
//   table.hline(stroke: 0.5pt),
//   [属性], [设置函数], [默认值], [生效阶段],
//   table.hline(stroke: 0.5pt),
//   [点大小], [#mono[glPointSize]], [1.0 像素], [光栅化，改变覆盖],
//   [线宽], [#mono[glLineWidth]], [1.0 像素], [光栅化，改变覆盖],
//   [线型], [#mono[glLineStipple]], [全 1，实线], [光栅化，逐像素掩蔽],
//   [颜色], [#mono[glColor3f] / #mono[glColor4f]], [(1,1,1,1) 白], [片元着色],
//   [填充模式], [#mono[glPolygonMode]], [#mono[GL_FILL]], [图元装配与光栅化],
//   table.hline(stroke: 0.5pt),
// ))

// == 多边形属性

// - 正反面由顶点绕向决定：#mono[glFrontFace(GL_CCW)] 把逆时针绕成的面定为正面（默认），#mono[glFrontFace(GL_CW)] 改为顺时针为正面 (p19)。
// - 绕向在投影到窗口坐标后按有符号面积判断，逆时针为正、顺时针为负，与顶点在三维空间中的实际朝向无关 (p19)。
// - 默认情况下两面都画；朝内的面以及被其他物体遮挡的面本不可见，剔除它们可显著减少绘制量，这是设置正反面的目的 (p19)。
// - 开启剔除：#mono[glEnable(GL_CULL_FACE)]；选择剔除哪一面：#mono[glCullFace(GL_BACK)]（默认，剔背面）、#mono[glCullFace(GL_FRONT)]（剔正面）、#mono[glCullFace(GL_FRONT_AND_BACK)]（两面都剔）(p19)。
// - 填充模式 #mono[glPolygonMode(face, mode)]：#mono[face] 取 #mono[GL_FRONT]、#mono[GL_BACK]、#mono[GL_FRONT_AND_BACK]；#mono[mode] 取 #mono[GL_POINT]（只画顶点）、#mono[GL_LINE]（只画边，线框）、#mono[GL_FILL]（填充，默认）(p18–23)。
// - 正反面可设不同模式，例如正面 #mono[GL_FILL]、背面 #mono[GL_LINE]，一次绘制同时得到实体与线框效果 (p19–23)。
// - #mono[GL_POINT] 与 #mono[GL_LINE] 画出的仍是同一批顶点与边，只是光栅化时不做内部填充，因此多边形约束（凸、共面）依然成立 (p22–23)。
// - 边缘标记与线框模式配合：剖分出来的内部边用 #mono[glEdgeFlag(GL_FALSE)] 抑制，避免线框图上出现多余的三角形边 (p22–23)。

// == 坐标系与变换 API

// - 三个矩阵栈：#mono[GL_MODELVIEW]（模型视图）、#mono[GL_PROJECTION]（投影）、#mono[GL_TEXTURE]（纹理）；#mono[glMatrixMode(mode)] 选择后续矩阵命令作用于哪一个 (p47)。
// - #mono[glLoadIdentity()] 把当前矩阵重置为单位矩阵，是所有矩阵设置的起点 (p47)。
// - #mono[glOrtho(left, right, bottom, top, near, far)] 生成正交投影矩阵，并用它右乘当前矩阵，把观察体映射到规范立方体 (p47)。
// - 顶点变换链：顶点 → 模型视图矩阵 → 投影矩阵 → 透视除法 → 视口映射 → 窗口坐标；光栅化在此之后产生片元 (p36–37)。
// - #mono[glViewport(x, y, w, h)] 指定窗口内的绘图区域，决定规范立方体到窗口像素的缩放与平移 (p46)。
// - 典型顺序：先 #mono[glutInit] 处理命令行，再用 #mono[glutInitDisplayMode(GLUT_SINGLE|GLUT_RGB)] 申请颜色模式与单缓存，然后 #mono[glutInitWindowSize]、#mono[glutCreateWindow]、#mono[glutDisplayFunc]，最后 #mono[init()] 与 #mono[glutMainLoop()] (p46)。
// - #mono[init()] 中先设背景色 #mono[glClearColor(0,0,0,1)]、当前颜色 #mono[glColor3f(1,1,1)]、明暗模型 #mono[glShadeModel(GL_SMOOTH)] (p47)。
// - #mono[glMatrixMode(mode)] 只切换后续矩阵命令的目标，本身不作变换 (p47)。
// - #mono[glLoadIdentity()] 把当前矩阵置单位阵；#mono[glOrtho(-1,1,-1,1,-1,1)] 右乘正交投影，得到 $[-1,1]^2$ 的视景体 (p47)。
// - 动画用 #mono[GLUT_DOUBLE] 申请双缓存，每帧画完调用 #mono[glutSwapBuffers()] 交换前后缓存，避免撕裂 (p46)。
// - 易错：#mono[glOrtho] 与 #mono[gluLookAt] 都是右乘当前矩阵；调用前忘写 #mono[glLoadIdentity] 会层层叠加，图形越画越小 (p47)。
