#import "prem.typ": mono

= 消隐,反走样:OpenGL
== OpenGL 消隐

=== 面剔除与深度测试的分工

- 面剔除按*朝向*整面丢弃，是物体级快速否定：#mono[glEnable(GL_CULL_FACE)] 打开，#mono[glCullFace(mode)] 选 #mono[GL_FRONT]、#mono[GL_BACK] 或 #mono[GL_FRONT_AND_BACK]；绕向与 #mono[glFrontFace] 的配合见 C3 (p13)。
- 深度测试按*距离*逐片元比较，是像素级精确判定，解决面与面之间的遮挡 (p14, p17)。
- 两者互补：剔除先砍掉约一半背面，只做剔除不解决互相遮挡，只做深度测试则浪费了整面丢弃的机会 (p13–14)。

=== 深度测试的状态设置

- 深度缓存为每像素存一个深度值，描述该像素到观察点的远近；通过测试的片元写入颜色并更新深度，不通过的直接丢弃 (p17)。
- 开关：#mono[glEnable(GL_DEPTH_TEST)] / #mono[glDisable(GL_DEPTH_TEST)]；比较函数 #mono[glDepthFunc(func)]，默认 #mono[GL_LESS] (p14)。
- 清除：每帧执行 #mono[glClear(GL_DEPTH_BUFFER_BIT)]，清除值由 #mono[glClearDepth] 设定 (p14)。
- 范围：#mono[glDepthRange(near, far)] 把规范化深度映射到窗口深度区间 (p14)。

设新片元深度为 $d$、缓存中已有深度为 $z$：

#table(
  columns: (auto, auto, 1fr),
  align: (left, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [func], [通过条件], [效果],
  table.hline(stroke: 0.5pt),
  [#mono[NEVER]], [永不通过], [该图元完全不画],
  [#mono[ALWAYS]], [总通过], [消隐失效，按绘制顺序覆盖],
  [#mono[LESS]], [$d < z$], [默认；更近者胜],
  [#mono[LEQUAL]], [$d <= z$], [等深度也通过，后画者覆盖],
  [#mono[EQUAL]], [$d = z$], [只画与缓存同深度的片元],
  [#mono[NOTEQUAL]], [$d != z$], [只画深度不同的片元],
  [#mono[GEQUAL]], [$d >= z$], [远者胜，反常设置],
  [#mono[GREATER]], [$d > z$], [远者胜，需把清除值改为远端],
  table.hline(stroke: 0.5pt),
)

函数名均省略前缀 #mono[GL]，完整写法如 #mono[GL_LESS] (p14)。常见错误：只清颜色不清深度，上一帧深度残留挡住新片元；改了比较方向却按默认值清除，#mono[GL_GREATER] 配清除值 $1.0$ 时没有片元能通过（$d > 1$ 不成立）；关掉深度测试后靠绘制顺序决定可见性，等于退回画家算法 (p14)。

== OpenGL 的四个缓存

缓存的组织与刷新属于硬件层，见 C16；这里只记 OpenGL 视角下的职责划分 (p16)。

#block(breakable: false, table(
  columns: (auto, auto, auto, 1fr),
  align: (left, center, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [缓存], [每像素内容], [作用], [关键调用],
  table.hline(stroke: 0.5pt),
  [颜色], [RGBA 位平面], [显示与颜色合成], [#mono[glClearColor] / #mono[glutSwapBuffers]],
  [深度], [一个深度值], [硬件隐藏面消除], [#mono[glDepthFunc] / #mono[glClear]],
  [模板], [一个整数值], [限定可写区域], [模板测试],
  [累积], [RGBA 累加和], [多次渲染的合成], [#mono[glAccum]],
  table.hline(stroke: 0.5pt),
))

=== 颜色缓存与深度缓存

- 颜色缓存由红、绿、蓝、Alpha 位平面组成，分*前缓存*（可见、正在显示）与*后缓存*（不可见、正在绘制） (p16)。
- 清除、设色、通道屏蔽与前后缓存交换分别用 #mono[glClear]、#mono[glClearColor]、#mono[glColorMask]、#mono[glutSwapBuffers]，参数与用法见 C3 (p16)。
- 双缓存让整帧画完再整体显示，避免看到画到一半的画面；刷新机制见 C16 (p16)。
- 深度缓存又称 Z 缓存，为每像素存一个深度值，是深度测试的存储基础：新片元更近（默认）才覆盖颜色并更新深度，不需要应用层排序，代价只是每像素一次比较 (p17)。

=== 模板缓存与累积缓存

- 模板缓存为每像素存一个整数模板值；模板测试决定哪些像素允许被绘制，是“区域许可”而非“距离比较”，与远近无关 (p17–18)。
- 用途：高级剪裁、绘制多个几何体的交集与差集、驾驶仿真中保证仪表盘不被场景遮挡 (p18)。
- 累积缓存同样存 RGBA，但*不能直接用于渲染输出*，只用于合成多次绘制：先在颜色缓存（通常是后缓存）渲染一帧，用 #mono[glAccum()] 按比例累加，重复后把合成图像复制回颜色缓存显示 (p19)。
- 用途：高质量的全局反走样、运动模糊、景深（对焦）(p19)。$n$ 次取平均 $c = frac(1, n) sum_(i=1)^n c_i$，随机误差按 $1 / sqrt(n)$ 下降，4 次只减半、16 次才减到四分之一，这是它开销大的原因 (p19)。

== 图元属性

=== 属性表模型

- 图素（图段）外观由属性决定；软件用一张*当前属性值表*加一组设置函数实现，扫描转换时按表中当前值输出 (p21)。
- 属性分三块：线型与线宽、区域填充属性、反走样 (p21)。


=== 线型：像素模板与斜率补偿

- 像素段方法：沿线路径交替输出实心段与空白段，两段长度（像素数）由*像素模板*（pixel mask）指定 (p22)。
- 模板是一维 0/1 序列，沿线的累计像素数循环查表：为 1 画当前颜色，为 0 跳过。实线是全 1 模板；虚线是“若干个 1 + 若干个 0”的短周期；点线是长周期里只留单个 1 (p22)。


=== 线宽：三种刷子

*线刷子*（line brush）：沿中心线每个采样位置放一个竖直的 $1 times w$ 笔刷（或水平的 $w times 1$ 笔刷）

- 实现最简单、效率最高，每步只写 $w$ 个像素，无额外存储；线宽为偶数像素时刷子无法关于中心线对称，整条线偏移半个像素。
- 斜线与水平（或垂直）线不一样粗：竖直刷子的垂直宽度 $w_(perp) = w cos theta$，$theta = 45 degree$ 时只有 $0.71 w$，斜线明显变细。
- 端点自然是水平或垂直切口，看起来不自然，需要线帽。

*方刷子*（square brush）：用 $w times w$ 的方形模板沿线盖章，垂直宽度 $w_(perp) = w (abs(cos theta) + abs(sin theta))$，$45 degree$ 处达 $sqrt(2) dot w$，斜线反而变粗。

- 斜线与水平线不一样粗，方向与线刷子相反；端点自带方线帽。

*区域填充刷子*：把任意 $m times n$ 的 0/1 模板当作笔刷，沿线盖章。

- 模板为 1 的位置点亮，线宽由模板在法向上的跨度决定；例：十字模板 $mat(0,1,1,1,0; 1,1,1,1,1; 0,1,1,1,0)$ 的线比单像素刷子宽，截面可任意指定，代价是每步遍历模板、效率最低。

#table(
  columns: (auto, auto, auto, auto),
  align: (left, center, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [刷子], [形状], [斜线宽度], [端点],
  table.hline(stroke: 0.5pt),
  [线刷子], [$1 times w$ 竖条或 $w times 1$ 横条], [$w cos theta$，变细], [水平/垂直切口],
  [方刷子], [$w times w$ 方块], [$w(abs(cos theta)+abs(sin theta))$，变粗], [自带方帽],
  [区域填充刷子], [$m times n$ 模板], [由模板法向跨度定], [由模板形状定],
  table.hline(stroke: 0.5pt),
)

=== 线帽

- 粗线是带宽度的带，端面即刷子截面，端点与拐角都不受控制 (p23–25)。
- *平线帽*（flat / butt）：端面过端点且垂直于路径，线长不变，端点被截平 。
- *凸方帽*（square）：线向两头各延伸半个线宽，再加方帽，总长增加一个线宽 。
- *圆帽*（round）：在方帽外加半径为半个线宽的填充半圆，端点圆滑，视觉最自然 。

=== 缺口与端点衔接

- *缺口*：接近水平的线与接近垂直的线汇合时，两条带在拐角外侧没有覆盖，露出楔形空隙 。
- 三种衔接（join）都在拐点外侧补几何 (p26)：

#table(
  columns: (auto, 1fr, auto, 1fr),
  align: (left, left, center, left),
  stroke: none,
  table.hline(stroke: 0.5pt),
  [衔接], [补法], [外伸距离], [特点],
  table.hline(stroke: 0.5pt),
  [斜角连接（miter）], [外侧两条边延长到交点], [$frac(w, 2 sin(phi / 2))$], [尖角锐利，锐角时外伸极长],
  [圆连接（round）], [以拐点为圆心补半径 $w / 2$ 的圆], [$w / 2$], [平滑，覆盖面积最大],
  [斜切连接（bevel）], [用一条直线切掉拐角外侧], [最小], [尖角被切平，面积最小],
  table.hline(stroke: 0.5pt),
)

$phi$ 为两段线之间的夹角（内角）。$phi = 90 degree$ 时斜角外伸 $0.707 w$；$phi$ 趋近 $0$（两段几乎反向折回）时分母趋零、外伸趋于无穷，因此实现必须设*斜角上限*（miter limit），超过上限即退化为斜切 (p26)。

=== 曲线上的线型与线宽

- 曲线切线方向连续变化，固定方向的刷子不再有效：同一条曲线上各点的 $theta$ 不同，投影宽度随之变化 (p29)。
- 线刷子：经过斜率为 $1$ 与 $-1$ 处必须切换刷子（竖直换水平），曲线接近水平与垂直处更粗 (p29)。
- 方刷子：接近水平与垂直处更细，$45 degree$ 处最粗 (p29)。
- 三种一致化做法：让刷子随切向旋转、始终沿法向盖章；改用圆弧刷子（圆盘截面各向同性，宽度与方向无关）；先求曲线两侧各偏移半个线宽的等距线，再填充两条等距线围成的区域 (p29)。
- 结论：一致线宽的本质是笔刷截面沿法向，等价于求曲线的等距线；圆盘刷子恒宽，是因为其支撑函数与方向无关 (p29)。
