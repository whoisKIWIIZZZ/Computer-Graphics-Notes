#import "prem.typ": mono

= 变换
$ T(d_x, d_y, d_z) = mat(1, 0, 0, d_x; 0, 1, 0, d_y; 0, 0, 1, d_z; 0, 0, 0, 1). $

绕坐标轴旋转，绕哪个轴转哪个坐标不变 (p12–13)：

$ R_z(theta) = mat(cos theta, -sin theta, 0, 0; sin theta, cos theta, 0, 0; 0, 0, 1, 0; 0, 0, 0, 1), R_x(theta) = mat(1, 0, 0, 0; 0, cos theta, -sin theta, 0; 0, sin theta, cos theta, 0; 0, 0, 0, 1), R_y(theta) = mat(cos theta, 0, sin theta, 0; 0, 1, 0, 0; -sin theta, 0, cos theta, 0; 0, 0, 0, 1). $

- $R_y$ 的两个 $sin$ 与 $R_x$、$R_z$ 反号：第一行第三列 $+sin theta$，第三行第一列 $-sin theta$，最易写错 (p13)。
- 旋转矩阵正交，$R^(-1) = R^T$；$4 times 4$ 只是把 $3 times 3$ 的块放左上 (p12–13, p18)。

$ S(s_x, s_y, s_z) = mat(s_x, 0, 0, 0; 0, s_y, 0, 0; 0, 0, s_z, 0; 0, 0, 0, 1), quad H(theta) = mat(1, cot theta, 0, 0; 0, 1, 0, 0; 0, 0, 1, 0; 0, 0, 0, 1). $

缩放对角元即三轴因子，$s_x != s_y$ 时球变椭球；错切矩阵:$x = x+y cot theta$。

== 复合变换

=== 顺序

- 同一变换服务大量顶点，构造 $M = A B C$ 的代价远小于逐点算 $M p$ (p22)；列向量约定 $p' = A B C p = A(B(C p))$，最右的 $C$ 最先作用 (p23)。
- 行向量约定 $p'^T = p^T C^T B^T A^T$，顺序与转置都反过来，读公式前先看约定 (p23)。
- 不可交换，$A B != B A$。例：$p = (0,1,0)$ 时 $T(1,0,0) R_z(90 degree) p = (0,0,0)$，而 $R_z(90 degree) T(1,0,0) p = (-1,1,0)$——后者把旋转中心一起搬走了 (p23)。

=== 绕任意点、任意轴

绕固定点 $p_f$ 旋转是“搬回—转—搬回” (p24)：

$ M = T(p_f) R(theta) T(-p_f). $

绕过原点的任意轴，两条路线 (p25)：

+ 欧拉角分解：$R = R_z (theta_z) R_y (theta_y) R_x (theta_x)$，分解不唯一，换顺序要换角度，顺序不可交换 (p25)。
+ 搬轴法：平移到过原点 → 把轴转到某坐标轴（如 $z$）→ 绕该轴转 $theta$ → 逐步逆回，
  $ M = T(p_0) R_a^(-1) R_z(theta) R_a T(-p_0) $，$R_a$ 把轴方向对到 $z$ 轴 (p24–25)。
+ 轴角（Rodrigues）公式，单位轴 $u = (x, y, z)$，$c = cos theta$、$s = sin theta$、$C = 1 - c$：

$ R = mat(c + x^2 C, x y C - z s, x z C + y s; y x C + z s, c + y^2 C, y z C - x s; z x C - y s, z y C + x s, c + z^2 C). $

展开成 $4 times 4$ 时补最后一行 $(0,0,0,1)$ 与最后一列 $(0,0,0,1)^T$。

=== 实例化

- 模型先做成“原点为中心、轴对齐、标准尺寸”的原型，所有实例共用同一份顶点数据。
- *实例变换*依次缩放定大小、定向定姿态、定位定位置，即 $M = T R S$；不同实例只换 $M$，几何与拓扑不动 (p26)。
