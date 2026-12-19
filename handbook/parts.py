"""常見電阻、電容的外觀插圖(示意,非等比例)。

全部用 matplotlib 的基本圖形畫成,不使用任何照片,沒有版權問題。
每格畫一種元件,格內座標約為 x、y ∈ [-1, 1]。
"""
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.patches import Circle, FancyBboxPatch, Polygon, Rectangle

LEAD = "#8c8c8c"     # 引腳
METAL = "#c9cdd1"    # 端電極、鋁殼
INK = "#1f1f1f"


def _grid(n_cols, labels):
    """建立 2 列 × n_cols 欄的畫格,每格下方標上元件名稱。"""
    fig, axes = plt.subplots(2, n_cols, figsize=(1.75 * n_cols, 3.3))
    axes = axes.ravel()
    for ax in axes:
        ax.set_xlim(-1, 1)
        ax.set_ylim(-1.15, 1)
        ax.set_aspect("equal")
        ax.axis("off")
    for ax, lab in zip(axes, labels):
        ax.text(0, -1.12, lab, ha="center", va="top", fontsize=9.5, color=INK, linespacing=1.35)
    for ax in axes[len(labels):]:
        ax.set_visible(False)
    fig.subplots_adjust(wspace=0.12, hspace=0.42, left=0.01, right=0.99, top=0.99, bottom=0.1)
    return fig, axes


def _box(ax, x, y, w, h, fc, ec=INK, r=0.0, lw=0.8, z=2):
    style = f"round,pad=0,rounding_size={r}" if r else "square,pad=0"
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle=style, fc=fc, ec=ec, lw=lw, zorder=z))


def _lead(ax, xs, ys, lw=1.6):
    ax.plot(xs, ys, color=LEAD, lw=lw, solid_capstyle="round", zorder=1)


# ==================== 電阻 ====================

def _axial(ax, body, bands, gaps):
    """軸向引腳電阻:body 為本體色,bands 為色環顏色,gaps 為各環位置。"""
    _lead(ax, [-0.98, 0.98], [0.15, 0.15])
    _box(ax, -0.58, -0.08, 1.16, 0.46, body, r=0.2)
    for x, c in zip(gaps, bands):
        ax.add_patch(Rectangle((x, -0.08), 0.085, 0.46, fc=c, ec="none", zorder=3))


def r_parts(save):
    labels = ["碳膜電阻\n(4 環)", "金屬膜電阻\n(5 環)", "晶片電阻\n(SMD,印 472)", "水泥電阻",
              "半固定可變電阻\n(Trimmer)", "合金分流電阻\n(Shunt)", "NTC 熱敏電阻"]
    fig, ax = _grid(4, labels)

    # 碳膜:米色本體,黃紫紅金 = 4.7 kΩ ±5%
    _axial(ax[0], "#e3cfa3", ["#f2c12e", "#7b3fa0", "#c8372d", "#c9a227"], [-0.36, -0.2, -0.04, 0.3])
    # 金屬膜:淺藍本體,棕黑黑紅棕 = 10 kΩ ±1%
    _axial(ax[1], "#8fb3d1", ["#6b3a1d", "#111111", "#111111", "#c8372d", "#6b3a1d"],
           [-0.4, -0.25, -0.1, 0.05, 0.32])

    # 晶片電阻:黑色本體、兩端金屬電極、白字
    a = ax[2]
    _box(a, -0.62, -0.15, 1.24, 0.62, "#262626")
    for x in (-0.62, 0.42):
        _box(a, x, -0.15, 0.2, 0.62, METAL, z=3)
    a.text(0, 0.16, "472", color="white", ha="center", va="center", fontsize=11, family="DejaVu Sans Mono", zorder=4)

    # 水泥電阻:白色長方塊、兩端引腳
    a = ax[3]
    _lead(a, [-0.98, 0.98], [0.15, 0.15])
    _box(a, -0.66, -0.13, 1.32, 0.56, "#f2f0ea")
    a.text(0, 0.15, "5W 10ΩJ", ha="center", va="center", fontsize=8, color="#444", zorder=4)

    # 半固定可變電阻:方形本體、圓形調整鈕、三支腳
    a = ax[4]
    for x in (-0.3, 0, 0.3):
        _lead(a, [x, x], [-0.85, -0.25])
    _box(a, -0.45, -0.3, 0.9, 0.9, "#3f6fa6", r=0.05)
    a.add_patch(Circle((0, 0.15), 0.3, fc="#f4f4f4", ec=INK, lw=0.8, zorder=3))
    a.plot([-0.2, 0.2], [0.15, 0.15], color=INK, lw=1.6, zorder=4)
    a.plot([0, 0], [-0.05, 0.35], color=INK, lw=1.6, zorder=4)
    a.text(0.36, 0.5, "103", fontsize=6.5, color="white", ha="right", va="center", zorder=4)

    # 合金分流電阻:金屬片,兩端折下當焊腳
    a = ax[5]
    a.add_patch(Polygon([(-0.8, -0.35), (-0.62, -0.35), (-0.55, 0.2), (0.55, 0.2), (0.62, -0.35),
                         (0.8, -0.35), (0.7, 0.42), (-0.7, 0.42)], closed=True,
                        fc="#c98b5a", ec=INK, lw=0.8, zorder=2))
    a.text(0, 0.31, "R005", ha="center", va="center", fontsize=8, color=INK, zorder=3)

    # NTC:環氧樹脂圓珠、兩條引腳
    a = ax[6]
    _lead(a, [-0.12, -0.12], [-0.9, 0.25])
    _lead(a, [0.12, 0.12], [-0.9, 0.25])
    a.add_patch(Circle((0, 0.4), 0.3, fc="#2c2c2c", ec=INK, lw=0.8, zorder=3))
    a.text(0, 0.4, "103", color="white", ha="center", va="center", fontsize=7.5, zorder=4)

    save(fig, "r_parts")


# ==================== 電容 ====================

def _radial_can(ax, x0, w, h, sleeve, stripe, text, y0=-0.3):
    """直立式圓柱電容(側視):sleeve 為外皮色,stripe 為負極色帶。"""
    _lead(ax, [x0 + w * 0.3, x0 + w * 0.3], [-0.98, y0])          # 長腳:+
    _lead(ax, [x0 + w * 0.7, x0 + w * 0.7], [-0.8, y0])           # 短腳:−
    _box(ax, x0, y0, w, h, sleeve, r=0.06)
    ax.add_patch(Rectangle((x0 + w * 0.68, y0), w * 0.24, h, fc=stripe, ec="none", zorder=3))
    for k in range(3):
        ax.text(x0 + w * 0.8, y0 + h * (0.22 + 0.28 * k), "−", ha="center", va="center",
                fontsize=8, color="#333", zorder=4)
    ax.text(x0 + w * 0.36, y0 + h / 2, text, rotation=90, ha="center", va="center",
            fontsize=7, color="white", zorder=4)


def c_parts(save):
    labels = ["積層陶瓷電容\n(MLCC,不印字)", "陶瓷圓片電容\n(印 104)", "鋁電解電容\n(側視、頂部防爆紋)",
              "SMD 鋁電解電容\n(頂視)", "鉭電容\n(色帶 = 正極)", "薄膜電容", "超級電容"]
    fig, ax = _grid(4, labels)

    # MLCC:淺褐色本體,兩端金屬電極,沒有印字
    a = ax[0]
    _box(a, -0.55, -0.1, 1.1, 0.55, "#c9a77a")
    for x in (-0.55, 0.37):
        _box(a, x, -0.1, 0.18, 0.55, METAL, z=3)

    # 陶瓷圓片電容:橘褐色圓片、兩條徑向引腳
    a = ax[1]
    _lead(a, [-0.18, -0.18], [-0.95, 0.15])
    _lead(a, [0.18, 0.18], [-0.95, 0.15])
    a.add_patch(Circle((0, 0.38), 0.42, fc="#d27f36", ec=INK, lw=0.8, zorder=3))
    a.text(0, 0.38, "104", ha="center", va="center", fontsize=10, color="#2a1a0a", zorder=4)

    # 鋁電解電容:側視圓柱 + 右上角頂視(K 字防爆紋)
    a = ax[2]
    _radial_can(a, -0.7, 0.8, 1.2, "#2d3d5c", "#c9ced6", "100µF 25V")
    a.add_patch(Circle((0.62, 0.55), 0.3, fc=METAL, ec=INK, lw=0.8, zorder=3))
    a.plot([0.62, 0.62], [0.33, 0.77], color="#666", lw=1, zorder=4)
    a.plot([0.62, 0.79], [0.55, 0.72], color="#666", lw=1, zorder=4)
    a.plot([0.62, 0.79], [0.55, 0.38], color="#666", lw=1, zorder=4)
    a.text(0.62, 0.12, "頂部", ha="center", va="center", fontsize=6.5, color="#555")

    # SMD 鋁電解:黑色底座(正極側兩角切角)、鋁殼、負極黑色半月標記
    a = ax[3]
    for x in (-0.85, 0.6):
        _box(a, x, -0.02, 0.25, 0.24, METAL, z=1)
    a.add_patch(Polygon([(-0.45, -0.55), (0.6, -0.55), (0.6, 0.75), (-0.45, 0.75), (-0.62, 0.58), (-0.62, -0.38)],
                        closed=True, fc="#2a2a2a", ec=INK, lw=0.8, zorder=2))
    a.add_patch(Circle((0, 0.1), 0.5, fc=METAL, ec=INK, lw=0.8, zorder=3))
    # 負極標記是弓形(圓弧 + 弦),不是扇形
    ang = np.radians(np.linspace(-58, 58, 40))
    seg = np.column_stack([0.5 * np.cos(ang), 0.1 + 0.5 * np.sin(ang)])
    a.add_patch(Polygon(seg, closed=True, fc="#2a2a2a", ec=INK, lw=0.8, zorder=4))
    a.text(-0.08, 0.1, "47", ha="center", va="center", fontsize=8, color=INK, zorder=5)
    a.text(-0.82, 0.55, "+", ha="center", va="center", fontsize=9, color=INK)

    # 鉭電容:黃色模壓本體,正極端有色帶
    a = ax[4]
    for x in (-0.66, 0.5):
        _box(a, x, -0.08, 0.16, 0.5, "#a9a9a9", z=1)
    _box(a, -0.55, -0.12, 1.1, 0.58, "#e7b53b")
    a.add_patch(Rectangle((-0.55, -0.12), 0.14, 0.58, fc="#7a4a1c", ec="none", zorder=3))
    a.text(0.07, 0.17, "106\n16V", ha="center", va="center", fontsize=7.5, color="#3a2a0a", linespacing=1.1, zorder=4)

    # 薄膜電容:方形塑膠殼、兩條引腳
    a = ax[5]
    _lead(a, [-0.3, -0.3], [-0.95, -0.2])
    _lead(a, [0.3, 0.3], [-0.95, -0.2])
    _box(a, -0.6, -0.25, 1.2, 0.85, "#e3c443", r=0.04)
    a.text(0, 0.18, "104J\n100V", ha="center", va="center", fontsize=8, color="#3a3010", linespacing=1.2, zorder=4)

    # 超級電容:圓柱、負極色帶
    _radial_can(ax[6], -0.4, 0.8, 1.2, "#3b3b3b", "#9a9a9a", "2.7V 10F")

    save(fig, "c_parts")


# ==================== 電感 ====================

COPPER = "#b8732e"
FERRITE = "#4a4a4a"


def _winding(ax, x0, x1, y0, y1, n, lw=1.4):
    """在 [x0, x1] 之間畫 n 圈斜向繞線(銅色)。"""
    xs = np.linspace(x0, x1, n)
    dx = (x1 - x0) / max(n - 1, 1) * 0.6
    for x in xs:
        ax.plot([x - dx / 2, x + dx / 2], [y0, y1], color=COPPER, lw=lw, solid_capstyle="round", zorder=4)


def _toroid(ax, cx, cy, r_out, r_in, n, colors=(COPPER,)):
    """環形磁芯加上沿徑向的繞線;colors 多於一種時分成多組繞組(共模電感)。"""
    ax.add_patch(Circle((cx, cy), r_out, fc="#5b5b5b", ec=INK, lw=0.8, zorder=2))
    ax.add_patch(Circle((cx, cy), r_in, fc="white", ec=INK, lw=0.8, zorder=3))
    groups = len(colors)
    span = 2 * np.pi / groups
    for g, col in enumerate(colors):
        start = g * span + span * 0.12
        for t in np.linspace(start, start + span * 0.76, n):
            ax.plot([cx + (r_in - 0.04) * np.cos(t), cx + (r_out + 0.04) * np.cos(t)],
                    [cy + (r_in - 0.04) * np.sin(t), cy + (r_out + 0.04) * np.sin(t)],
                    color=col, lw=1.3, zorder=4)


def l_parts(save):
    labels = ["色碼電感\n(軸向,外觀像電阻)", "工字電感\n(徑向,未遮蔽)", "環形電感\n(Toroid)",
              "SMD 功率電感\n(遮蔽型,印 100)", "積層晶片電感\n(不印字)", "共模電感\n(兩組繞線)",
              "磁環 / 磁珠\n(套在導線上)"]
    fig, ax = _grid(4, labels)

    # 色碼電感:綠色本體,棕黑黑金 = 10 µH ±5%(單位 µH)
    _axial(ax[0], "#6f9d6a", ["#6b3a1d", "#111111", "#111111", "#c9a227"], [-0.36, -0.2, -0.04, 0.3])

    # 工字電感:黑色工字型磁芯,中間繞銅線,兩條引腳往下
    a = ax[1]
    _lead(a, [-0.25, -0.25], [-0.95, -0.4])
    _lead(a, [0.25, 0.25], [-0.95, -0.4])
    _box(a, -0.55, -0.45, 1.1, 0.14, FERRITE)
    _box(a, -0.55, 0.55, 1.1, 0.14, FERRITE)
    _box(a, -0.32, -0.31, 0.64, 0.86, COPPER, ec="#6e4318")
    for y in np.linspace(-0.25, 0.48, 9):
        a.plot([-0.32, 0.32], [y, y + 0.03], color="#6e4318", lw=0.6, zorder=4)

    # 環形電感:灰色環形磁芯,沿徑向繞線
    _toroid(ax[2], 0, 0.12, 0.62, 0.3, 16)
    _lead(ax[2], [-0.25, -0.25], [-0.95, -0.45])
    _lead(ax[2], [0.25, 0.25], [-0.95, -0.45])

    # SMD 功率電感:黑色方塊,頂面印 100(= 10 µH),兩側端子
    a = ax[3]
    for x in (-0.72, 0.56):
        _box(a, x, -0.3, 0.16, 0.5, METAL, z=1)
    _box(a, -0.6, -0.5, 1.2, 1.1, "#2b2b2b", r=0.05)
    a.text(0, 0.05, "100", ha="center", va="center", fontsize=10, color="#d8d8d8", zorder=4)

    # 積層晶片電感:外形和 MLCC、晶片電阻幾乎一樣
    a = ax[4]
    _box(a, -0.55, -0.1, 1.1, 0.5, "#8a7f72")
    for x in (-0.55, 0.37):
        _box(a, x, -0.1, 0.18, 0.5, METAL, z=3)

    # 共模電感:環形磁芯上兩組對稱繞線,四支腳
    a = ax[5]
    _toroid(a, 0, 0.12, 0.62, 0.3, 9, colors=(COPPER, "#d19a5a"))
    for x in (-0.45, -0.15, 0.15, 0.45):
        _lead(a, [x, x], [-0.95, -0.5])

    # 磁環:套在電纜上的鐵氧體圓筒
    a = ax[6]
    a.plot([-1, 1], [0.15, 0.15], color="#222", lw=5, solid_capstyle="butt", zorder=1)
    _box(a, -0.42, -0.2, 0.84, 0.7, "#555", r=0.08, z=2)
    a.plot([-0.42, 0.42], [0.15, 0.15], color="#777", lw=0.6, ls=":", zorder=3)

    save(fig, "l_parts")


# ==================== 突波保護元件 ====================

def s_parts(save):
    labels = ["圓片壓敏電阻\n(MOV,印 14D471K)", "SMD 壓敏電阻\n(外觀像 MLCC)", "二極氣體放電管\n(GDT)",
              "三極氣體放電管\n(中間腳接地)", "SMD TVS\n(SMB,色帶 = 陰極)", "軸向 TVS\n(DO-15)", "TVS 陣列\n(SOT-23,資料線用)"]
    fig, ax = _grid(4, labels)

    # 圓片 MOV:藍色圓片,兩條徑向引腳
    a = ax[0]
    _lead(a, [-0.2, -0.2], [-0.95, 0.1])
    _lead(a, [0.2, 0.2], [-0.95, 0.1])
    a.add_patch(Circle((0, 0.35), 0.5, fc="#2f5f9e", ec=INK, lw=0.8, zorder=3))
    a.text(0, 0.35, "14D\n471K", ha="center", va="center", fontsize=8.5, color="white", linespacing=1.1, zorder=4)

    # SMD 壓敏電阻:灰色本體、兩端電極
    a = ax[1]
    _box(a, -0.55, -0.1, 1.1, 0.5, "#9c9c94")
    for x in (-0.55, 0.37):
        _box(a, x, -0.1, 0.18, 0.5, METAL, z=3)

    # 二極 GDT:陶瓷圓筒 + 兩端金屬帽,軸向引腳
    a = ax[2]
    _lead(a, [-0.98, 0.98], [0.15, 0.15])
    _box(a, -0.35, -0.15, 0.7, 0.6, "#e8e2d4")
    for x in (-0.5, 0.35):
        _box(a, x, -0.18, 0.15, 0.66, METAL, z=3)
    a.text(0, 0.15, "230", ha="center", va="center", fontsize=8, color="#444", zorder=4)

    # 三極 GDT:兩端帽 + 中間電極環,三條引腳往下
    a = ax[3]
    _box(a, -0.6, 0.05, 1.2, 0.55, "#e8e2d4")
    for x in (-0.72, 0.57):
        _box(a, x, 0.02, 0.15, 0.61, METAL, z=3)
    _box(a, -0.07, 0.02, 0.14, 0.61, METAL, z=3)
    for x in (-0.65, 0.0, 0.65):
        _lead(a, [x, x], [-0.95, 0.05])

    # SMD TVS(SMB):黑色本體、白色陰極色帶、兩端彎腳
    a = ax[4]
    for x in (-0.68, 0.52):
        _box(a, x, -0.12, 0.16, 0.42, METAL, z=1)
    _box(a, -0.55, -0.2, 1.1, 0.6, "#262626")
    a.add_patch(Rectangle((-0.5, -0.2), 0.1, 0.6, fc="#dcdcdc", ec="none", zorder=3))
    a.text(0.07, 0.1, "KE", ha="center", va="center", fontsize=8.5, color="#cfcfcf", zorder=4)

    # 軸向 TVS:黑色圓柱、色帶
    a = ax[5]
    _lead(a, [-0.98, 0.98], [0.15, 0.15])
    _box(a, -0.45, -0.07, 0.9, 0.44, "#262626", r=0.1)
    a.add_patch(Rectangle((-0.36, -0.07), 0.09, 0.44, fc="#dcdcdc", ec="none", zorder=3))

    # TVS 陣列 SOT-23:小黑塊三支腳
    a = ax[6]
    for x in (-0.3, 0.3):
        _lead(a, [x, x], [-0.35, -0.1], lw=2.2)
    _lead(a, [0, 0], [0.45, 0.7], lw=2.2)
    _box(a, -0.5, -0.12, 1.0, 0.58, "#262626", r=0.03)
    a.text(0, 0.17, "ESD", ha="center", va="center", fontsize=7.5, color="#cfcfcf", zorder=4)

    save(fig, "s_parts")


# ==================== 保險絲 ====================

def _cartridge(ax, body, cap_w, glass=True, wire=True, text=None):
    """管狀保險絲:兩端金屬帽 + 中間管身;玻璃管可看到內部熔絲。"""
    _box(ax, -0.62 + cap_w, -0.08, 1.24 - 2 * cap_w, 0.46, body, z=2)
    for x in (-0.62, 0.62 - cap_w):
        _box(ax, x, -0.11, cap_w, 0.52, METAL, z=3)
    if wire:
        xs = np.linspace(-0.62 + cap_w, 0.62 - cap_w, 60)
        ax.plot(xs, 0.15 + 0.02 * np.sin(xs * 40), color="#555", lw=0.8, zorder=3)
    if text:
        ax.text(0, 0.15, text, ha="center", va="center", fontsize=7, color="#333", zorder=4)


def f_parts(save):
    labels = ["玻璃管保險絲\n(5 × 20 mm,快斷)", "陶瓷管保險絲\n(內填石英砂)", "圓形微型保險絲\n(TR5,印 T 2A)",
              "SMD 晶片保險絲\n(1206)", "片式保險絲\n(汽車用)", "自恢復保險絲\n(PPTC 插件)", "自恢復保險絲\n(PPTC SMD)"]
    fig, ax = _grid(4, labels)

    # 玻璃管:淡藍透明管身,看得到中間的熔絲
    _cartridge(ax[0], "#e4eef3", 0.2)
    # 陶瓷管:白色不透明,印額定值
    _cartridge(ax[1], "#f1ede4", 0.2, wire=False, text="T3.15AH\n250V")
    # TR5:黑色圓柱帽、兩支腳往下
    a = ax[2]
    _lead(a, [-0.2, -0.2], [-0.95, -0.15])
    _lead(a, [0.2, 0.2], [-0.95, -0.15])
    _box(a, -0.4, -0.2, 0.8, 0.85, "#2a2a2a", r=0.1)
    a.text(0, 0.22, "T\n2A", ha="center", va="center", fontsize=8, color="#ddd", linespacing=1.1, zorder=4)
    # SMD 晶片保險絲:外形像晶片電阻,常印字母代碼
    a = ax[3]
    _box(a, -0.55, -0.1, 1.1, 0.5, "#f2f2ee")
    for x in (-0.55, 0.37):
        _box(a, x, -0.1, 0.18, 0.5, METAL, z=3)
    a.text(0, 0.15, "N", ha="center", va="center", fontsize=9, color="#333", zorder=4)
    # 片式保險絲:彩色塑膠本體、兩片金屬插腳
    a = ax[4]
    for x in (-0.3, 0.12):
        _box(a, x, -0.9, 0.18, 0.6, METAL, z=1)
    _box(a, -0.45, -0.35, 0.9, 1.0, "#e7c93a", r=0.06)
    a.text(0, 0.15, "20", ha="center", va="center", fontsize=11, color="#333", zorder=4)
    # PPTC 插件:黃色或綠色扁平圓片、兩支彎腳
    a = ax[5]
    _lead(a, [-0.2, -0.2], [-0.95, 0.05])
    _lead(a, [0.2, 0.2], [-0.95, 0.05])
    _box(a, -0.48, 0.0, 0.96, 0.75, "#e3b72f", r=0.2, z=3)
    a.text(0, 0.38, "R110", ha="center", va="center", fontsize=8, color="#3a2a0a", zorder=4)
    # PPTC SMD:深色本體、兩端電極
    a = ax[6]
    _box(a, -0.55, -0.12, 1.1, 0.55, "#4d6b3c")
    for x in (-0.55, 0.37):
        _box(a, x, -0.12, 0.18, 0.55, METAL, z=3)

    save(fig, "f_parts")


# ==================== X / Y 電容 ====================

def x_parts(save):
    labels = ["X2 薄膜電容\n(方形塑殼)", "X2 薄膜電容\n(灰色款)", "Y1 陶瓷圓片電容\n(藍色、長引腳)", "Y2 薄膜電容",
              "SMD 安規電容\n(大尺寸 MLCC)", "電源插座濾波器\n(內含 X、Y 電容)"]
    fig, ax = _grid(4, labels)

    # X2 薄膜:塑殼印等級與交流額定電壓
    a = ax[0]
    _lead(a, [-0.35, -0.35], [-0.95, -0.25])
    _lead(a, [0.35, 0.35], [-0.95, -0.25])
    _box(a, -0.72, -0.3, 1.44, 1.05, "#e3c443", r=0.04)
    a.text(0, 0.22, "MKP X2\n0.47µF\n310V~", ha="center", va="center", fontsize=7.5, color="#3a3010", linespacing=1.15, zorder=4)

    a = ax[1]
    _lead(a, [-0.3, -0.3], [-0.95, -0.2])
    _lead(a, [0.3, 0.3], [-0.95, -0.2])
    _box(a, -0.6, -0.25, 1.2, 0.85, "#a9b0b5", r=0.04)
    a.text(0, 0.18, "X2 104K\n275VAC", ha="center", va="center", fontsize=7.5, color="#202020", linespacing=1.2, zorder=4)

    # Y1 陶瓷圓片:藍色、圓片較厚、引腳間距大
    a = ax[2]
    _lead(a, [-0.25, -0.25], [-0.95, 0.1])
    _lead(a, [0.25, 0.25], [-0.95, 0.1])
    a.add_patch(Circle((0, 0.38), 0.5, fc="#3b6fb6", ec=INK, lw=0.8, zorder=3))
    a.text(0, 0.38, "Y1\n222M\n400V~", ha="center", va="center", fontsize=7, color="#f2f2f2", linespacing=1.1, zorder=4)

    # Y2 薄膜:小方形塑殼
    a = ax[3]
    _lead(a, [-0.25, -0.25], [-0.95, -0.2])
    _lead(a, [0.25, 0.25], [-0.95, -0.2])
    _box(a, -0.5, -0.25, 1.0, 0.75, "#e3c443", r=0.04)
    a.text(0, 0.12, "Y2\n4n7\n300V~", ha="center", va="center", fontsize=7, color="#3a3010", linespacing=1.1, zorder=4)

    # SMD 安規電容:比一般 MLCC 長,拉開端電極距離
    a = ax[4]
    _box(a, -0.75, -0.1, 1.5, 0.55, "#c9a77a")
    for x in (-0.75, 0.57):
        _box(a, x, -0.1, 0.18, 0.55, METAL, z=3)

    # 插座濾波器:金屬殼 + C14 插座輪廓
    a = ax[5]
    _box(a, -0.8, -0.6, 1.6, 1.3, "#c9cdd1", r=0.05)
    a.add_patch(Polygon([(-0.45, 0.45), (0.45, 0.45), (0.45, -0.15), (0.25, -0.38), (-0.25, -0.38), (-0.45, -0.15)],
                        closed=True, fc="#2a2a2a", ec=INK, lw=0.8, zorder=3))
    for x, y in ((-0.22, 0.05), (0.22, 0.05), (0, 0.27)):
        _box(a, x - 0.04, y - 0.09, 0.08, 0.18, METAL, z=4)
    for x in (-0.68, 0.6):
        a.add_patch(Circle((x, 0.05), 0.06, fc="#888", ec=INK, lw=0.6, zorder=3))

    save(fig, "x_parts")


# ==================== 光耦合器 ====================

def _dip(ax, n_side, w, h, fc="#2a2a2a", text=None, dot=True, y0=-0.1, pitch=0.28, gull=False):
    """DIP / SOP 封裝俯視:黑色本體、上下兩排引腳、1 號腳圓點。"""
    xs = [(-(n_side - 1) / 2 + i) * pitch for i in range(n_side)]
    for x in xs:
        for sgn in (1, -1):
            yy = y0 + sgn * h / 2
            L = 0.12 if gull else 0.2
            _box(ax, x - 0.05, yy if sgn > 0 else yy - L, 0.1, L, METAL, z=1)
    _box(ax, -w / 2, y0 - h / 2, w, h, fc, r=0.03)
    if dot:
        ax.add_patch(Circle((-w / 2 + 0.12, y0 - h / 2 + 0.12), 0.05, fc="#666", ec="none", zorder=4))
    if text:
        ax.text(0, y0, text, ha="center", va="center", fontsize=7.5, color="#ddd", linespacing=1.15, zorder=4)


def o_parts(save):
    labels = ["DIP-4\n(電晶體輸出)", "DIP-6\n(有基極腳)", "SOP-4\n(SMD)", "寬體 SO-8\n(高速、長爬電距離)",
              "DIP-6 光 TRIAC\n(交流負載驅動)", "光 MOS 繼電器\n(DIP-4,白色本體)"]
    fig, ax = _grid(4, labels)
    _dip(ax[0], 2, 0.75, 0.8, text="817\nC")
    _dip(ax[1], 3, 1.0, 0.8, text="4N35")
    _dip(ax[2], 2, 0.62, 0.55, text="357", gull=True, pitch=0.25)
    _dip(ax[3], 4, 1.35, 0.95, text="6N137", gull=True, pitch=0.3)
    _dip(ax[4], 3, 1.0, 0.8, text="MOC\n3041")
    _dip(ax[5], 2, 0.75, 0.8, fc="#eeeeea", text=None)
    ax[5].text(0, -0.1, "AQY\n212", ha="center", va="center", fontsize=7.5, color="#333", linespacing=1.15, zorder=4)
    save(fig, "o_parts")


# ==================== 變壓器 ====================

STEEL = "#7d8287"


def t_parts(save):
    labels = ["EI 矽鋼片變壓器\n(工頻)", "環形變壓器\n(工頻)", "EE 鐵氧體變壓器\n(開關電源)", "小型脈衝 / 驅動變壓器\n(SMD)",
              "比流器 (CT)\n(導線穿過中心)", "PCB 安裝型工頻變壓器\n(封膠)"]
    fig, ax = _grid(4, labels)

    # EI 變壓器:矽鋼片疊成的外框、中間露出線包、上方固定鐵片
    a = ax[0]
    _box(a, -0.8, -0.55, 1.6, 1.2, STEEL)
    for y in np.linspace(-0.5, 0.6, 12):
        a.plot([-0.8, 0.8], [y, y], color="#5a5f63", lw=0.4, zorder=3)
    _box(a, -0.45, -0.55, 0.9, 1.2, COPPER, ec="#6e4318", z=4)
    a.text(0, 0.05, "230V/12V\n20VA", ha="center", va="center", fontsize=6.5, color="#3a2410", linespacing=1.15, zorder=5)
    _box(a, -0.95, -0.75, 1.9, 0.2, "#9aa0a5", z=5)

    # 環形變壓器:外層包黃色絕緣帶,中間有固定孔
    a = ax[1]
    a.add_patch(Circle((0, 0.05), 0.75, fc="#d9c27a", ec=INK, lw=0.8, zorder=2))
    a.add_patch(Circle((0, 0.05), 0.3, fc="white", ec=INK, lw=0.8, zorder=3))
    for t in np.linspace(0, 2 * np.pi, 28, endpoint=False):
        a.plot([0.32 * np.cos(t), 0.73 * np.cos(t)], [0.05 + 0.32 * np.sin(t), 0.05 + 0.73 * np.sin(t)],
               color="#b9a35e", lw=0.6, zorder=3)
    for dx, c in ((-0.2, "#c0392b"), (0.0, "#222"), (0.2, "#2c5aa0")):
        a.plot([dx, dx + 0.1], [-0.7, -1.0], color=c, lw=1.6, zorder=1)

    # EE 鐵氧體變壓器:黑色磁芯上下夾住線架,線架兩側排針
    a = ax[2]
    _box(a, -0.7, -0.35, 1.4, 0.75, "#e9e2cf")
    _box(a, -0.55, 0.4, 1.1, 0.3, FERRITE)
    _box(a, -0.55, -0.65, 1.1, 0.3, FERRITE)
    _box(a, -0.55, -0.35, 1.1, 0.75, "#d4a06a", ec="#6e4318", z=2)
    a.add_patch(Rectangle((-0.55, -0.05), 1.1, 0.1, fc="#f2d64b", ec="none", zorder=3))
    for x in np.linspace(-0.6, 0.6, 5):
        _lead(a, [x, x], [-0.95, -0.65])

    # 小型 SMD 脈衝變壓器
    a = ax[3]
    for x in np.linspace(-0.45, 0.45, 4):
        _box(a, x - 0.05, 0.3, 0.1, 0.15, METAL, z=1)
        _box(a, x - 0.05, -0.45, 0.1, 0.15, METAL, z=1)
    _box(a, -0.6, -0.32, 1.2, 0.64, "#2b2b2b", r=0.04)
    a.text(0, 0, "PE-6", ha="center", va="center", fontsize=7.5, color="#ccc", zorder=4)

    # 比流器:環形本體,導線從中心穿過
    a = ax[4]
    a.add_patch(Circle((0, 0.1), 0.65, fc="#2b2b2b", ec=INK, lw=0.8, zorder=2))
    a.add_patch(Circle((0, 0.1), 0.28, fc="white", ec=INK, lw=0.8, zorder=3))
    a.plot([-1, 1], [0.1, 0.1], color=COPPER, lw=4, zorder=4, solid_capstyle="butt")
    a.text(0, 0.48, "1:1000", ha="center", va="center", fontsize=6.5, color="#ccc", zorder=4)
    for x in (-0.15, 0.15):
        _lead(a, [x, x], [-0.95, -0.5])

    # PCB 安裝型工頻變壓器:封膠塑膠殼
    a = ax[5]
    _box(a, -0.75, -0.55, 1.5, 1.15, "#3a3a3a", r=0.04)
    a.text(0, 0.05, "2×9V\n3.2VA", ha="center", va="center", fontsize=7, color="#ddd", linespacing=1.15, zorder=4)
    for x in (-0.55, -0.3, 0.3, 0.55):
        _lead(a, [x, x], [-0.95, -0.55])

    save(fig, "t_parts")


# ==================== 二極體 ====================

def _axdiode(ax, body, band, w, h, text=None, tcol="#ddd", glass=False):
    """軸向二極體:本體 + 陰極色帶(右側)。"""
    _lead(ax, [-0.98, 0.98], [0.15, 0.15])
    _box(ax, -w / 2, 0.15 - h / 2, w, h, body, r=min(h / 2, 0.12))
    ax.add_patch(Rectangle((w / 2 - 0.16, 0.15 - h / 2), 0.1, h, fc=band, ec="none", zorder=3))
    if glass:
        ax.plot([-w / 2 + 0.08, w / 2 - 0.2], [0.15, 0.15], color="#444", lw=1.2, zorder=3)
    if text:
        ax.text(-0.06, 0.15, text, ha="center", va="center", fontsize=6.5, color=tcol, zorder=4)


def d_parts(save):
    labels = ["整流二極體 DO-41\n(1N4007,白帶 = 陰極)", "小訊號二極體 DO-35\n(1N4148,玻璃封裝)", "大電流整流 DO-201\n(1N5408)",
              "SMD 二極體 SMA\n(色帶 = 陰極)", "SOT-23 雙二極體", "TO-220 雙蕭特基\n(共陰極)", "橋式整流器\n(四合一)", "LED 5 mm\n(長腳 = 陽極)"]
    fig, ax = _grid(4, labels)
    _axdiode(ax[0], "#222", "#ddd", 0.7, 0.36, "4007")
    _axdiode(ax[1], "#e98b3a", "#222", 0.5, 0.22, glass=True)
    _axdiode(ax[2], "#222", "#ddd", 0.9, 0.55, "5408")
    a = ax[3]
    for x in (-0.62, 0.48):
        _box(a, x, -0.05, 0.14, 0.35, METAL, z=1)
    _box(a, -0.5, -0.15, 1.0, 0.6, "#2b2b2b")
    a.add_patch(Rectangle((0.28, -0.15), 0.1, 0.6, fc="#aaa", ec="none", zorder=3))
    a.text(-0.1, 0.15, "SS34", ha="center", va="center", fontsize=7, color="#ccc", zorder=4)
    a = ax[4]
    for x, y in ((-0.22, -0.32), (0.22, -0.32), (0, 0.48)):
        _box(a, x - 0.05, y, 0.1, 0.14, METAL, z=1)
    _box(a, -0.38, -0.2, 0.76, 0.7, "#2b2b2b")
    a.text(0, 0.15, "A7", ha="center", va="center", fontsize=7.5, color="#ccc", zorder=4)
    a = ax[5]
    _box(a, -0.42, 0.25, 0.84, 0.55, METAL, r=0.03)
    a.add_patch(Circle((0, 0.55), 0.11, fc="white", ec=INK, lw=0.7, zorder=3))
    _box(a, -0.42, -0.4, 0.84, 0.68, "#2b2b2b")
    a.text(0, -0.08, "MBR\n20100", ha="center", va="center", fontsize=6.5, color="#ccc", linespacing=1.1, zorder=4)
    for x in (-0.25, 0, 0.25):
        _lead(a, [x, x], [-0.95, -0.4])
    a = ax[6]
    _box(a, -0.65, -0.3, 1.3, 0.75, "#2b2b2b", r=0.04)
    a.text(0, 0.08, "~  +  −  ~", ha="center", va="center", fontsize=8, color="#ccc", zorder=4)
    for x in (-0.45, -0.15, 0.15, 0.45):
        _lead(a, [x, x], [-0.95, -0.3])
    a = ax[7]
    _lead(a, [-0.15, -0.15], [-0.95, -0.15])
    _lead(a, [0.15, 0.15], [-0.75, -0.15])
    _box(a, -0.3, -0.15, 0.6, 0.6, "#d9534f", r=0.0)
    a.add_patch(Circle((0, 0.45), 0.3, fc="#d9534f", ec=INK, lw=0.8, zorder=3))
    a.add_patch(Rectangle((-0.3, 0.44), 0.6, 0.03, fc="#d9534f", ec="none", zorder=4))
    _box(a, -0.36, -0.2, 0.72, 0.08, "#d9534f")
    save(fig, "d_parts")


# ==================== 電晶體 ====================

def _tab_pkg(ax, bw, bh, tab_h, hole_r, text, n_leads=3, lead_len=0.55, pitch=0.25, y_body=-0.4, fs=6.5):
    """TO-220 / TO-247 類:上方金屬散熱片(有孔)+ 黑色本體 + 下方引腳。"""
    _box(ax, -bw / 2, y_body + bh - 0.02, bw, tab_h, METAL, r=0.03)
    if hole_r:
        ax.add_patch(Circle((0, y_body + bh + tab_h * 0.5), hole_r, fc="white", ec=INK, lw=0.7, zorder=3))
    _box(ax, -bw / 2, y_body, bw, bh, "#2b2b2b")
    ax.text(0, y_body + bh / 2, text, ha="center", va="center", fontsize=fs, color="#ccc", linespacing=1.1, zorder=4)
    xs = [(-(n_leads - 1) / 2 + i) * pitch for i in range(n_leads)]
    for x in xs:
        _lead(ax, [x, x], [y_body - lead_len, y_body])


def q_parts(save):
    labels = ["TO-92\n(BC547、2N3904)", "SOT-23\n(小訊號 BJT/MOSFET)", "SOT-223", "SO-8\n(功率 MOSFET)",
              "DPAK (TO-252)", "TO-220", "TO-247\n(IGBT、高壓 MOSFET)", "TO-3 金屬殼\n(2N3055,早期功率)"]
    fig, ax = _grid(4, labels)
    a = ax[0]
    for x in (-0.18, 0, 0.18):
        _lead(a, [x, x], [-0.95, -0.15], lw=1.3)
    a.add_patch(Polygon([(-0.34, -0.15), (0.34, -0.15), (0.34, 0.35), (0.25, 0.5), (-0.25, 0.5), (-0.34, 0.35)],
                        closed=True, fc="#2b2b2b", ec=INK, lw=0.8, zorder=2))
    a.text(0, 0.15, "BC\n547", ha="center", va="center", fontsize=6.5, color="#ccc", linespacing=1.05, zorder=4)
    a = ax[1]
    for x, y in ((-0.22, -0.32), (0.22, -0.32), (0, 0.48)):
        _box(a, x - 0.05, y, 0.1, 0.14, METAL, z=1)
    _box(a, -0.38, -0.2, 0.76, 0.7, "#2b2b2b")
    a.text(0, 0.15, "1AM", ha="center", va="center", fontsize=7.5, color="#ccc", zorder=4)
    a = ax[2]
    _box(a, -0.3, 0.38, 0.6, 0.18, METAL, z=1)
    for x in (-0.3, 0, 0.3):
        _box(a, x - 0.06, -0.62, 0.12, 0.22, METAL, z=1)
    _box(a, -0.48, -0.42, 0.96, 0.82, "#2b2b2b")
    a.text(0, 0, "Z44N", ha="center", va="center", fontsize=7, color="#ccc", zorder=4)
    _dip(ax[3], 4, 0.95, 0.65, text="4410", y0=0.0, pitch=0.25, gull=True)
    a = ax[4]
    _box(a, -0.42, 0.1, 0.84, 0.45, METAL, r=0.03, z=1)
    _box(a, -0.42, -0.4, 0.84, 0.62, "#2b2b2b")
    a.text(0, -0.1, "D4N", ha="center", va="center", fontsize=7, color="#ccc", zorder=4)
    for x in (-0.25, 0.25):
        _box(a, x - 0.05, -0.68, 0.1, 0.28, METAL, z=1)
    _tab_pkg(ax[5], 0.8, 0.68, 0.5, 0.11, "IRF\n540N")
    _tab_pkg(ax[6], 1.05, 0.9, 0.55, 0.13, "IGBT\n40N60", pitch=0.32, lead_len=0.5, y_body=-0.5)
    a = ax[7]
    from matplotlib.patches import Ellipse
    a.add_patch(Ellipse((0, 0.05), 1.85, 0.95, fc=METAL, ec=INK, lw=0.8, zorder=2))
    for x in (-0.68, 0.68):
        a.add_patch(Circle((x, 0.05), 0.08, fc="white", ec=INK, lw=0.6, zorder=3))
    a.add_patch(Circle((0, 0.05), 0.33, fc="#c9c9c9", ec=INK, lw=0.8, zorder=3))
    a.text(0, 0.05, "2N\n3055", ha="center", va="center", fontsize=6, color="#333", linespacing=1.05, zorder=4)
    save(fig, "q_parts")
