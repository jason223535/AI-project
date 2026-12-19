"""產生手冊用的所有圖表(SVG)。

曲線圖用 matplotlib,電路圖用 schemdraw。
標示「示意」的曲線是典型趨勢,實際數值以各廠 datasheet 為準。
"""
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
import schemdraw
import schemdraw.elements as elm
from matplotlib import font_manager
from matplotlib.patches import FancyBboxPatch, Polygon, Rectangle

import parts

OUT = Path(__file__).parent / "build" / "fig"

# ---- 全域樣式:中文字型、黑白列印也能辨識 ----
CJK = "Noto Sans CJK TC"
if CJK not in {f.name for f in font_manager.fontManager.ttflist}:
    raise SystemExit("找不到 Noto Sans CJK TC,請先安裝 fonts-noto-cjk")
plt.rcParams.update({
    "font.family": [CJK, "DejaVu Sans"],
    "axes.unicode_minus": False,
    "font.size": 9,
    "axes.titlesize": 10,
    "axes.labelsize": 9,
    "legend.fontsize": 8,
    "axes.grid": True,
    "grid.alpha": 0.35,
    "grid.linewidth": 0.5,
    "axes.spines.top": False,
    "axes.spines.right": False,
    "svg.fonttype": "path",
})
schemdraw.config(fontsize=11, font=CJK, lw=1.4)

# 灰階 + 磚紅強調色(同 style.css 的 --accent),靠線型區分,黑白列印也能辨識
C = ["#1f1f1f", "#8b3a1e", "#6b6b6b", "#9a9a9a", "#444444"]
LS = ["-", "--", "-.", ":", (0, (5, 1, 1, 1))]


def save(fig, name):
    fig.savefig(OUT / f"{name}.svg", bbox_inches="tight")
    plt.close(fig)


def save_sd(d, name):
    d.save(str(OUT / f"{name}.svg"), transparent=True)


# ==================== 電阻 ====================

def r_symbols():
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.4)
        elm.ResistorIEC().label("IEC 符號", loc="bottom", ofst=0.25)
        elm.Gap().right().length(1.2)
        elm.Resistor().label("ANSI 符號", loc="bottom", ofst=0.25)
        elm.Gap().right().length(1.2)
        elm.PotentiometerIEC().label("可變電阻(電位器)", loc="bottom", ofst=0.25)
        elm.Gap().right().length(1.2)
        elm.Thermistor().label("熱敏電阻", loc="bottom", ofst=0.25)
    save_sd(d, "r_symbols")


# 色碼:名稱、色值、數字、倍率、公差
COLOR_CODE = [
    ("黑", "#000000", 0, "×1", ""),
    ("棕", "#7b3f00", 1, "×10", "±1%"),
    ("紅", "#d32f2f", 2, "×100", "±2%"),
    ("橙", "#f57c00", 3, "×1k", ""),
    ("黃", "#fbc02d", 4, "×10k", ""),
    ("綠", "#388e3c", 5, "×100k", "±0.5%"),
    ("藍", "#1976d2", 6, "×1M", "±0.25%"),
    ("紫", "#7b1fa2", 7, "×10M", "±0.1%"),
    ("灰", "#9e9e9e", 8, "", "±0.05%"),
    ("白", "#ffffff", 9, "", ""),
    ("金", "#c9a227", "", "×0.1", "±5%"),
    ("銀", "#c0c0c0", "", "×0.01", "±10%"),
]


def r_colorcode():
    """畫一顆 4 色環電阻 (黃紫紅金 = 4.7 kΩ ±5%) 並標示各環意義。"""
    fig, ax = plt.subplots(figsize=(6.2, 1.9))
    ax.set_xlim(0, 10)
    ax.set_ylim(0, 3)
    ax.axis("off")
    ax.plot([0.3, 2.4], [1.5, 1.5], color="#777", lw=2.5)  # 引腳
    ax.plot([7.6, 9.7], [1.5, 1.5], color="#777", lw=2.5)
    ax.add_patch(FancyBboxPatch((2.3, 0.85), 5.4, 1.3,
                                boxstyle="round,pad=0.02,rounding_size=0.55",
                                fc="#e8d3a8", ec="#8a6d3b", lw=1))
    bands = [(2.85, "黃", "#fbc02d", "第 1 位數\n4"),
             (3.95, "紫", "#7b1fa2", "第 2 位數\n7"),
             (5.05, "紅", "#d32f2f", "倍率\n×100"),
             (6.6, "金", "#c9a227", "公差\n±5%")]
    for x, nm, col, txt in bands:
        ax.add_patch(Rectangle((x, 0.85), 0.42, 1.3, fc=col, ec="#333", lw=0.4))
        ax.text(x + 0.21, 2.35, txt, ha="center", va="bottom", fontsize=8)
        ax.text(x + 0.21, 0.6, nm, ha="center", va="top", fontsize=8, color="#333")
    ax.text(5.0, 0.0, "47 × 100 = 4,700 Ω = 4.7 kΩ ±5%",
            ha="center", va="bottom", fontsize=10, weight="bold")
    save(fig, "r_colorcode")


def r_divider_led():
    """(a) 分壓器、(b) LED 限流,各自一張圖,說明文字放在 HTML 圖說。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.4)
        vin = d.add(elm.SourceV().up().label("$V_{in}$", loc="left", ofst=0.3))
        d.add(elm.Line().right().length(1.6))
        d.add(elm.ResistorIEC().down().label("$R_1$", loc="bottom"))
        mid = d.add(elm.Dot())
        d.add(elm.ResistorIEC().down().label("$R_2$", loc="bottom"))
        d.add(elm.Line().left().length(1.6))
        d.add(elm.Line().right().at(mid.center).length(1.4))
        d.add(elm.Dot(open=True).label("$V_{out}$", loc="right"))
        d.add(elm.Ground().at(vin.start))
    save_sd(d, "r_divider")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.4)
        src = d.add(elm.SourceV().up().label("5 V", loc="left", ofst=0.3))
        d.add(elm.Line().right().length(1.6))
        d.add(elm.ResistorIEC().down().label("R = 330 Ω", loc="bottom"))
        d.add(elm.LED().down().label("LED ($V_F$ ≈ 2 V)", loc="bottom", ofst=0.5))
        d.add(elm.Line().left().length(1.6))
        d.add(elm.Ground().at(src.start))
    save_sd(d, "r_led")


def r_temp():
    fig, (a1, a2) = plt.subplots(1, 2, figsize=(7.2, 2.7))
    T = np.linspace(-55, 155, 300)
    for i, (tcr, lab) in enumerate([(25, "薄膜 ±25 ppm/°C"),
                                    (100, "金屬膜 ±100 ppm/°C"),
                                    (200, "厚膜晶片 ±200 ppm/°C")]):
        a1.plot(T, tcr * 1e-6 * (T - 25) * 100, color=C[i], ls=LS[i], label=lab)
    a1.plot(T, 3930e-6 * (T - 25) * 100 / 20, color=C[3], ls=LS[3],
            label="銅 +3930 ppm/°C(縮小 20 倍)")
    a1.set_xlabel("溫度 (°C)")
    a1.set_ylabel("ΔR / R₂₅ (%)")
    a1.legend(loc="upper left", frameon=False)

    Tk = T + 273.15
    r_ntc = 10e3 * np.exp(3950 * (1 / Tk - 1 / 298.15))  # 10 kΩ, B=3950
    a2.semilogy(T, r_ntc, color=C[0], label="NTC 10 kΩ, B=3950")
    # PTC(陶瓷型):居禮點約 120 °C 後阻值暴增,示意
    r_ptc = 100 * (1 + 0.002 * (T - 25)) * (1 + 1e4 / (1 + np.exp(-(T - 125) / 4)))
    a2.semilogy(T, r_ptc, color=C[1], ls="--", label="PTC 100 Ω(示意)")
    a2.set_xlabel("溫度 (°C)")
    a2.set_ylabel("阻值 (Ω,對數)")
    a2.legend(loc="upper center", frameon=False)
    fig.tight_layout()
    save(fig, "r_temp")


def r_derating():
    fig, ax = plt.subplots(figsize=(4.6, 2.5))
    ax.plot([-55, 70, 155], [100, 100, 0], color=C[0], lw=2)
    ax.fill_between([-55, 70, 155], [100, 100, 0], color=C[0], alpha=0.08)
    ax.axhline(50, color=C[1], ls="--", lw=1)
    ax.text(-50, 53, "實務建議:常溫下用到 50% 以內", color=C[1], fontsize=8)
    ax.annotate("70 °C 以上開始降額", xy=(70, 100), xytext=(88, 104),
                arrowprops=dict(arrowstyle="->", lw=0.8), fontsize=8)
    ax.annotate("155 °C 時降至 0", xy=(155, 0), xytext=(105, 18),
                arrowprops=dict(arrowstyle="->", lw=0.8), fontsize=8)
    ax.set_xlim(-60, 165)
    ax.set_ylim(0, 120)
    ax.set_xlabel("環境溫度 (°C)")
    ax.set_ylabel("允許功率 (% 額定)")
    save(fig, "r_derating")


# ==================== 電容 ====================

def c_symbols():
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.4)
        elm.Capacitor().label("無極性", loc="bottom", ofst=0.25)
        elm.Gap().right().length(1.2)
        elm.Capacitor(polar=True).label("有極性(電解)", loc="bottom", ofst=0.25)
        elm.Gap().right().length(1.2)
        elm.CapacitorVar().label("可變電容", loc="bottom", ofst=0.25)
    save_sd(d, "c_symbols")


def c_rc_curve():
    fig, ax = plt.subplots(figsize=(6.4, 2.7))
    t = np.linspace(0, 6, 400)
    ax.plot(t, 1 - np.exp(-t), color=C[0], lw=1.8, label="充電  v = V(1 − e^(−t/τ))")
    ax.plot(t, np.exp(-t), color=C[1], lw=1.8, ls="--", label="放電  v = V·e^(−t/τ)")
    for n in range(1, 6):
        v = 1 - np.exp(-n)
        ax.plot([n, n], [0, v], color="#999", lw=0.6, ls=":")
        ax.plot(n, v, "o", ms=3, color=C[0])
        ax.text(n, v + 0.04, f"{v*100:.1f}%", ha="center", fontsize=7.5, color=C[0])
        ax.plot(n, np.exp(-n), "o", ms=3, color=C[1])
        ax.text(n + 0.08, np.exp(-n) + 0.04, f"{np.exp(-n)*100:.1f}%", fontsize=7.5, color=C[1])
    ax.set_xticks(range(7))
    ax.set_xticklabels(["0"] + [f"{n}τ" for n in range(1, 7)])
    ax.set_xlabel("時間(以時間常數 τ = RC 為單位)")
    ax.set_ylabel("電容電壓 / V")
    ax.set_ylim(0, 1.12)
    ax.legend(loc="center right", frameon=False)
    save(fig, "c_rc_curve")


def c_model():
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=1.8)
        d += elm.Dot(open=True)
        d += elm.ResistorIEC().right().label("ESR")
        d += elm.Inductor2(loops=3).right().label("ESL")
        d += (a := elm.Dot())
        d += elm.Line().up().length(1.0)
        d += elm.ResistorIEC().right().length(2.4).label("$R_{leak}$")
        d += elm.Line().down().length(1.0)
        d += (b := elm.Dot())
        d += elm.Capacitor().endpoints(a.center, b.center).label("C", loc="bottom")
        d += elm.Line().right().at(b.center).length(0.8)
        d += elm.Dot(open=True)
    save_sd(d, "c_model")


def c_impedance():
    fig, ax = plt.subplots(figsize=(6.4, 3.0))
    f = np.logspace(1, 9, 600)
    w = 2 * np.pi * f
    parts = [
        ("MLCC 100 nF(ESR 15 mΩ, ESL 0.6 nH)", 100e-9, 0.015, 0.6e-9),
        ("鋁電解 100 µF(ESR 0.15 Ω, ESL 8 nH)", 100e-6, 0.15, 8e-9),
    ]
    for i, (lab, Cv, esr, esl) in enumerate(parts):
        z = np.abs(esr + 1j * (w * esl - 1 / (w * Cv)))
        ax.loglog(f, z, color=C[i], ls=LS[i], lw=1.6, label=lab)
        srf = 1 / (2 * np.pi * np.sqrt(esl * Cv))
        ax.plot(srf, esr, "v", color=C[i], ms=5)
        ax.text(srf, esr * 0.45, f"SRF ≈ {srf/1e6:.2g} MHz" if srf > 1e6 else f"SRF ≈ {srf/1e3:.3g} kHz",
                ha="center", va="top", fontsize=7.5, color=C[i])
    ideal = 1 / (w * 100e-9)
    ax.loglog(f, ideal, color="#999", lw=0.8, ls=":", label="理想 100 nF")
    ax.text(15, 2.5e-4, "← 電容性區:|Z| ≈ 1/(2πfC)", fontsize=8)
    ax.text(1.2e6, 2.5e-4, "電感性區:|Z| ≈ 2πf·ESL →", fontsize=8)
    ax.set_ylim(1e-4, 1e6)
    ax.set_xlabel("頻率 (Hz)")
    ax.set_ylabel("|Z| (Ω)")
    ax.legend(loc="upper right", frameon=False)
    save(fig, "c_impedance")


def c_temp():
    """MLCC 介電材料的溫度特性(示意,包絡線依 EIA 定義)。"""
    fig, ax = plt.subplots(figsize=(6.0, 2.8))
    T = np.linspace(-55, 125, 300)
    ax.plot(T, 0.003 * (T - 25), color=C[0], lw=1.8, label="C0G (NP0):±30 ppm/°C,幾乎不變")
    x7r = -11 * ((T - 25) / 100) ** 2 + 2.5 * np.sin((T - 25) / 60)
    ax.plot(T, x7r, color=C[1], ls="--", lw=1.6, label="X7R:−55~125 °C 內 ±15%")
    m = T <= 85
    x5r = -9 * ((T[m] - 25) / 70) ** 2 + 2 * np.sin((T[m] - 25) / 45)
    ax.plot(T[m], x5r, color=C[2], ls="-.", lw=1.6, label="X5R:−55~85 °C 內 ±15%")
    m2 = (T >= -30) & (T <= 85)
    y5v = 20 * np.exp(-((T[m2] - 12) / 18) ** 2) - 80 * (np.clip(T[m2] - 12, 0, None) / 73) ** 1.4 \
        - 55 * (np.clip(12 - T[m2], 0, None) / 42) ** 1.6
    ax.plot(T[m2], y5v, color=C[3], ls=":", lw=1.8, label="Y5V:−30~85 °C 內 +22/−82%")
    ax.axhspan(-15, 15, color=C[1], alpha=0.06)
    ax.set_xlabel("溫度 (°C)")
    ax.set_ylabel("ΔC / C₂₅ (%)")
    ax.set_ylim(-90, 30)
    ax.legend(loc="lower left", frameon=False)
    save(fig, "c_temp")


def c_dcbias():
    """MLCC DC 偏壓造成的容值衰減(示意,以常見規格為例)。"""
    fig, ax = plt.subplots(figsize=(6.0, 2.7))
    v = np.linspace(0, 6.3, 200)
    curves = [
        ("10 µF 6.3 V X5R 0402", 2.2),
        ("10 µF 6.3 V X5R 0603", 3.0),
        ("10 µF 10 V X7R 1206", 6.5),
    ]
    for i, (lab, v50) in enumerate(curves):
        dc = -100 * (v / v50) ** 1.8 / (1 + (v / v50) ** 1.8)
        ax.plot(v, dc, color=C[i], ls=LS[i], lw=1.6, label=lab)
    ax.plot(v, 0 * v, color=C[3], ls=":", lw=1.6, label="C0G(無 DC 偏壓效應)")
    ax.axvline(5, color="#999", lw=0.7, ls="--")
    ax.text(5.05, -8, "5 V 工作點", fontsize=8, color="#555")
    ax.set_xlabel("施加 DC 電壓 (V)")
    ax.set_ylabel("ΔC (%)")
    ax.set_ylim(-90, 8)
    ax.legend(loc="lower left", frameon=False)
    save(fig, "c_dcbias")


def c_circuits():
    """(a) 電源去耦、(b) RC 低通,各自一張圖。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("VCC", loc="left"))
        d.add(elm.Line().right().length(1.0))
        n1 = d.add(elm.Dot())
        d.add(elm.Capacitor(polar=True).down().label("10 µF", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Line().right().at(n1.center).length(1.8))
        n2 = d.add(elm.Dot())
        d.add(elm.Capacitor().down().label("100 nF", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Line().right().at(n2.center).length(1.0))
        d.add(elm.Ic(pins=[elm.IcPin(side="left")], size=(1.8, 1.4),
                     label="IC", lblsize=12).anchor("inL1"))
        d.add(elm.Label().at(n2.center).label("VDD", loc="top", ofst=(0.95, 0.15)))
    save_sd(d, "c_decoupling")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.4)
        d.add(elm.Dot(open=True).label("$v_{in}$", loc="left"))
        d.add(elm.ResistorIEC().right().label("R"))
        o = d.add(elm.Dot())
        d.add(elm.Capacitor().down().label("C", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Line().right().at(o.center).length(1.4))
        d.add(elm.Dot(open=True).label("$v_{out}$", loc="right"))
    save_sd(d, "c_rc_lpf")


def c_lpf():
    fig, ax = plt.subplots(figsize=(5.6, 2.5))
    x = np.logspace(-2, 2, 400)  # f / fc
    g = 20 * np.log10(1 / np.sqrt(1 + x ** 2))
    ax.semilogx(x, g, color=C[0], lw=1.8, label="一階 RC 低通")
    ax.semilogx(x, np.where(x < 1, 0, -20 * np.log10(x)), color="#999", ls="--", lw=0.8, label="漸近線")
    ax.plot(1, -3.01, "o", color=C[1])
    ax.annotate("f = f_c 時 −3 dB", xy=(1, -3), xytext=(1.6, 2),
                arrowprops=dict(arrowstyle="->", lw=0.8), fontsize=8)
    ax.text(12, -16, "−20 dB/decade", fontsize=8, color=C[0])
    ax.set_xlabel("f / f_c")
    ax.set_ylabel("增益 (dB)")
    ax.set_ylim(-42, 6)
    ax.legend(loc="lower left", frameon=False)
    save(fig, "c_lpf")


def c_ripple():
    """全波整流 + 濾波電容的漣波波形。"""
    fig, ax = plt.subplots(figsize=(6.4, 2.5))
    f = 60.0
    t = np.linspace(0, 3 / f, 3000)
    vp = 1.0
    rect = vp * np.abs(np.sin(2 * np.pi * f * t))
    tau = 0.045  # R_load·C(s)
    vc = np.zeros_like(t)
    vc[0] = 0
    dt = t[1] - t[0]
    for k in range(1, len(t)):
        decayed = vc[k - 1] * np.exp(-dt / tau)
        vc[k] = max(rect[k], decayed)
    ax.plot(t * 1e3, rect, color="#999", lw=0.9, ls="--", label="整流後(未濾波)")
    ax.plot(t * 1e3, vc, color=C[0], lw=1.8, label="加濾波電容後")
    lo = vc[len(t) // 2:].min()
    ax.plot([42, 53], [1.0, 1.0], color="#777", lw=0.6, ls=":")
    ax.plot([49, 53], [lo, lo], color="#777", lw=0.6, ls=":")
    ax.annotate("", xy=(52, 1.0), xytext=(52, lo), arrowprops=dict(arrowstyle="<->", lw=0.8))
    ax.text(52.6, (1 + lo) / 2, "ΔV", fontsize=8, va="center")
    ax.set_xlim(-1, 56)
    ax.set_xlabel("時間 (ms)")
    ax.set_ylabel("電壓 / V_peak")
    ax.set_ylim(0, 1.15)
    ax.legend(loc="lower right", frameon=False)
    save(fig, "c_ripple")


# ==================== 電感 ====================

def l_symbols():
    """空心、磁芯、可調電感的符號。磁芯以線圈上方兩條平行線表示。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.4)
        elm.Inductor2(loops=4).label("空心電感", loc="bottom", ofst=0.25)
        elm.Gap().right().length(1.2)
        core = elm.Inductor2(loops=4).label("磁芯電感", loc="bottom", ofst=0.25)
        for dy in (0.42, 0.56):
            elm.Line().at((core.start[0] + 0.25, core.start[1] + dy)).to((core.end[0] - 0.25, core.end[1] + dy)).linewidth(1.2)
        elm.Gap().right().at(core.end).length(1.2)
        var = elm.Inductor2(loops=4).label("可調電感", loc="bottom", ofst=0.25)
        elm.Line().at((var.start[0] + 0.3, var.start[1] - 0.45)).to((var.end[0] - 0.3, var.end[1] + 0.75)).linewidth(1.0)
        a = (var.end[0] - 0.3, var.end[1] + 0.75)
        elm.Line().at(a).to((a[0] - 0.28, a[1] - 0.04)).linewidth(1.0)
        elm.Line().at(a).to((a[0] - 0.12, a[1] - 0.25)).linewidth(1.0)
    save_sd(d, "l_symbols")


def l_model():
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=1.8)
        d += elm.Dot(open=True)
        d += elm.Line().right().length(0.6)
        d += (a := elm.Dot())
        d += elm.ResistorIEC().right().label("DCR")
        d += elm.Inductor2(loops=3).right().label("L")
        d += (b := elm.Dot())
        d += elm.Line().right().length(0.6)
        d += elm.Dot(open=True)
        d += elm.Line().up().at(a.center).length(1.1)
        d += (c := elm.Capacitor().right().tox(b.center).label("$C_p$"))
        d += elm.Line().down().toy(b.center)
        d += elm.Line().down().at(a.center).length(1.1)
        d += elm.ResistorIEC().right().tox(b.center).label("$R_{core}$", loc="bottom")
        d += elm.Line().up().toy(b.center)
    save_sd(d, "l_model")


def l_impedance():
    """10 µH 功率電感的阻抗頻率特性(以典型參數計算)。"""
    fig, ax = plt.subplots(figsize=(6.4, 2.9))
    f = np.logspace(3, 9, 600)
    w = 2 * np.pi * f
    L, dcr, cp, rc = 10e-6, 0.03, 5e-12, 15e3
    zs = dcr + 1j * w * L
    z = 1 / (1 / zs + 1j * w * cp + 1 / rc)
    ax.loglog(f, np.abs(z), color=C[0], lw=1.8, label="10 µH 功率電感(DCR 30 mΩ, Cp 5 pF)")
    ax.loglog(f, w * L, color="#999", lw=0.8, ls=":", label="理想 10 µH:|Z| = 2πfL")
    srf = 1 / (2 * np.pi * np.sqrt(L * cp))
    ax.plot(srf, np.abs(z).max(), "^", color=C[1], ms=5)
    ax.text(srf * 1.25, np.abs(z).max(), f"SRF ≈ {srf/1e6:.0f} MHz", fontsize=8, color=C[1], va="center")
    ax.text(2e3, 2e3, "電感性區:|Z| ≈ 2πfL →", fontsize=8)
    ax.text(1.2e8, 3, "← 電容性區", fontsize=8)
    ax.set_ylim(1e-2, 1e5)
    ax.set_xlabel("頻率 (Hz)")
    ax.set_ylabel("|Z| (Ω)")
    ax.legend(loc="lower right", frameon=False)
    save(fig, "l_impedance")


def l_rl_curve():
    fig, ax = plt.subplots(figsize=(6.4, 2.6))
    t = np.linspace(0, 6, 400)
    ax.plot(t, 1 - np.exp(-t), color=C[0], lw=1.8, label="接上電源  i = (V/R)(1 − e^(−t/τ))")
    ax.plot(t, np.exp(-t), color=C[1], lw=1.8, ls="--", label="經電阻續流  i = I₀·e^(−t/τ)")
    for n in (1, 3, 5):
        v = 1 - np.exp(-n)
        ax.plot(n, v, "o", ms=3, color=C[0])
        ax.text(n, v + 0.05, f"{v*100:.1f}%", ha="center", fontsize=7.5, color=C[0])
    ax.set_xticks(range(7))
    ax.set_xticklabels(["0"] + [f"{n}τ" for n in range(1, 7)])
    ax.set_xlabel("時間(以時間常數 τ = L/R 為單位)")
    ax.set_ylabel("電感電流 / 最終值")
    ax.set_ylim(0, 1.15)
    ax.legend(loc="center right", frameon=False)
    save(fig, "l_rl_curve")


def l_sat():
    """電感值隨直流電流下降(示意):鐵氧體為硬飽和,金屬粉末為軟飽和。"""
    fig, ax = plt.subplots(figsize=(6.0, 2.7))
    i = np.linspace(0, 10, 400)
    fer = 10 / (1 + (i / 4.6) ** 6.1)
    pwd = 10 / (1 + (i / 11.9) ** 1.6)
    ax.plot(i, fer, color=C[0], lw=1.8, label="鐵氧體磁芯(有氣隙):硬飽和")
    ax.plot(i, pwd, color=C[1], lw=1.8, ls="--", label="金屬粉末 / 一體成型:軟飽和")
    ax.axhline(7, color="#999", lw=0.7, ls=":")
    ax.text(0.15, 7.15, "L 下降 30%", fontsize=8, color="#555")
    for x, col in ((4.0, C[0]), (7.0, C[1])):
        ax.plot([x, x], [0, 7], color=col, lw=0.7, ls=":")
        ax.text(x, 0.7, f"I_sat ≈ {x:.0f} A", fontsize=8, color=col, ha="center",
                bbox=dict(fc="white", ec="none", pad=1))
    ax.set_xlabel("直流電流 (A)")
    ax.set_ylabel("電感值 (µH)")
    ax.set_ylim(0, 11)
    ax.legend(loc="upper right", frameon=False)
    save(fig, "l_sat")


def l_bead():
    """磁珠的阻抗特性(以典型 600 Ω @ 100 MHz 規格計算)。"""
    fig, ax = plt.subplots(figsize=(6.0, 2.7))
    f = np.logspace(6, 9.3, 500)
    w = 2 * np.pi * f
    L, rp, cpar, rdc = 1.0e-6, 700, 1.5e-12, 0.1
    z = rdc + 1 / (1 / rp + 1 / (1j * w * L) + 1j * w * cpar)
    ax.semilogx(f, np.abs(z), color=C[0], lw=1.8, label="|Z|")
    ax.semilogx(f, z.real, color=C[1], lw=1.6, ls="--", label="R(電阻成分,把雜訊轉成熱)")
    ax.semilogx(f, z.imag, color=C[2], lw=1.6, ls="-.", label="X(電抗成分)")
    ax.axhline(0, color="#999", lw=0.6)
    ax.axvline(100e6, color="#999", lw=0.6, ls=":")
    ax.text(105e6, -430, "100 MHz", fontsize=8, color="#555")
    ax.set_xlabel("頻率 (Hz)")
    ax.set_ylabel("阻抗 (Ω)")
    ax.set_ylim(-450, 800)
    ax.legend(loc="lower left", frameon=False)
    save(fig, "l_bead")


def l_circuits():
    """(a) Buck 降壓電路、(b) 繼電器線圈的飛輪二極體。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.SourceV().up().label("$V_{in}$", loc="left"))
        d.add(elm.Line().right().length(0.6))
        d.add(elm.Switch().right().label("Q"))
        sw = d.add(elm.Dot().label("SW", loc="top"))
        d.add(elm.Inductor2(loops=3).right().label("L"))
        o = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.4))
        ro = d.add(elm.Dot())
        d.add(elm.ResistorIEC().down().label("負載", loc="bottom"))
        g3 = d.add(elm.Line().left().length(1.4))
        d.add(elm.Capacitor().down().at(o.center).label("C", loc="bottom"))
        d.add(elm.Diode().up().at((sw.center[0], g3.end[1])).to(sw.center).label("D", loc="bottom"))
        d.add(elm.Line().left().at(g3.end).tox(0))
        d.add(elm.Ground().at((sw.center[0], g3.end[1])))
        d.add(elm.Line().right().at(ro.center).length(0.9))
        d.add(elm.Dot(open=True).label("$V_{out}$", loc="right"))
    save_sd(d, "l_buck")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("+12 V", loc="left"))
        d.add(elm.Line().right().length(1.0))
        a = d.add(elm.Dot())
        d.add(elm.Inductor2(loops=4).down().label("繼電器\n線圈", loc="top"))
        b = d.add(elm.Dot())
        d.add(elm.Switch().down().label("開關\n(電晶體)", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Line().right().at(a.center).length(1.4))
        d.add(elm.Diode().down().reverse().toy(b.center).label("D", loc="bottom"))
        d.add(elm.Line().left().tox(b.center))
    save_sd(d, "l_relay")


def l_buck_wave():
    """Buck 電路的開關節點電壓與電感電流(連續導通模式)。"""
    fig, (a1, a2) = plt.subplots(2, 1, figsize=(6.4, 3.0), sharex=True,
                                 gridspec_kw=dict(height_ratios=[1, 1.4], hspace=0.12))
    T, D = 1.0, 0.42
    t = np.linspace(0, 3, 1200)
    ph = (t % T) / T
    on = ph < D
    a1.plot(t, np.where(on, 1, 0), color=C[0], lw=1.5)
    a1.set_ylabel("V_SW")
    a1.set_yticks([0, 1]); a1.set_yticklabels(["0", "V_in"])
    a1.set_ylim(-0.15, 1.3)
    a1.annotate("", xy=(1, 1.15), xytext=(1 + D, 1.15), arrowprops=dict(arrowstyle="<->", lw=0.7))
    a1.text(1 + D / 2, 1.18, "D·T", ha="center", va="bottom", fontsize=8)
    a1.annotate("", xy=(2, 1.15), xytext=(3, 1.15), arrowprops=dict(arrowstyle="<->", lw=0.7))
    a1.text(2.5, 1.18, "T = 1/f", ha="center", va="bottom", fontsize=8)
    io, di = 1.0, 0.4
    il = np.where(on, io - di / 2 + di * ph / D, io + di / 2 - di * (ph - D) / (1 - D))
    a2.plot(t, il, color=C[1], lw=1.8, label="電感電流 i_L")
    a2.axhline(io, color="#999", lw=0.8, ls="--", label="平均值 = 輸出電流")
    a2.annotate("", xy=(2 + D, io + di / 2), xytext=(2 + D, io - di / 2), arrowprops=dict(arrowstyle="<->", lw=0.7))
    a2.text(2 + D + 0.04, io, "ΔI", fontsize=8, va="center")
    a2.set_ylim(0.6, 1.35)
    a2.set_yticks([])
    a2.set_ylabel("i_L")
    a2.set_xticks([])
    a2.set_xlabel("時間")
    a2.legend(loc="upper right", frameon=False, ncol=2)
    save(fig, "l_buck_wave")


def l_lc_lpf():
    fig, ax = plt.subplots(figsize=(6.0, 2.7))
    x = np.logspace(-1.3, 1.5, 500)  # f / f0
    for i, q in enumerate((0.5, 0.707, 3)):
        h = 1 / (1 - x ** 2 + 1j * x / q)
        ax.semilogx(x, 20 * np.log10(np.abs(h)), color=C[i], ls=LS[i], lw=1.6, label=f"LC 低通,Q = {q}")
    ax.semilogx(x, 20 * np.log10(1 / np.abs(1 + 1j * x)), color=C[3], ls=":", lw=1.4, label="RC 一階(參考)")
    ax.text(3.2, -48, "−40 dB/decade", fontsize=8)
    ax.text(1.25, 8, "Q 高時在 f₀ 附近有峰值", fontsize=8, color=C[2])
    ax.set_xlabel("f / f₀")
    ax.set_ylabel("增益 (dB)")
    ax.set_ylim(-60, 15)
    ax.legend(loc="lower left", frameon=False)
    save(fig, "l_lc_lpf")


def l_parts():
    parts.l_parts(save)


# ==================== 突波保護元件 ====================

def s_symbols():
    """壓敏電阻、氣體放電管、單向與雙向 TVS 的符號(直接用 matplotlib 畫)。"""
    fig, axes = plt.subplots(1, 4, figsize=(7.0, 1.5))
    k = dict(color="#1f1f1f", lw=1.4, solid_capstyle="round")
    for a in axes:
        a.set_xlim(-1.2, 1.2); a.set_ylim(-0.75, 0.6); a.set_aspect("equal"); a.axis("off")
    # 壓敏電阻:矩形 + 斜線(下端帶一小段水平線)
    a = axes[0]
    a.plot([-1.1, -0.5], [0, 0], **k); a.plot([0.5, 1.1], [0, 0], **k)
    a.add_patch(Rectangle((-0.5, -0.18), 1.0, 0.36, fc="none", ec="#1f1f1f", lw=1.4))
    a.plot([-0.45, -0.25, 0.45], [-0.38, -0.38, 0.38], **k)
    a.text(0, -0.7, "壓敏電阻 (MOV)", ha="center", fontsize=9)
    # GDT:圓 + 兩個相對電極 + 圓點表示氣體
    a = axes[1]
    a.add_patch(plt.Circle((0, 0), 0.38, fc="none", ec="#1f1f1f", lw=1.4))
    a.plot([-1.1, -0.1], [0, 0], **k); a.plot([0.1, 1.1], [0, 0], **k)
    a.plot([-0.1, -0.1], [-0.15, 0.15], **k); a.plot([0.1, 0.1], [-0.15, 0.15], **k)
    a.plot(0, 0.24, "o", ms=2.5, color="#1f1f1f")
    a.text(0, -0.7, "氣體放電管 (GDT)", ha="center", fontsize=9)
    # 單向 TVS:二極體三角形 + 兩端彎折的陰極線
    a = axes[2]
    a.plot([-1.1, -0.25], [0, 0], **k); a.plot([0.2, 1.1], [0, 0], **k)
    a.add_patch(Polygon([(-0.25, -0.25), (-0.25, 0.25), (0.2, 0)], closed=True, fc="none", ec="#1f1f1f", lw=1.4))
    a.plot([0.1, 0.2, 0.2, 0.3], [0.32, 0.25, -0.25, -0.32], **k)
    a.text(0, -0.7, "單向 TVS", ha="center", fontsize=9)
    # 雙向 TVS:兩個背對背三角形 + 中間彎折線
    a = axes[3]
    a.plot([-1.1, -0.6], [0, 0], **k); a.plot([0.6, 1.1], [0, 0], **k)
    a.add_patch(Polygon([(-0.6, -0.25), (-0.6, 0.25), (0, 0)], closed=True, fc="none", ec="#1f1f1f", lw=1.4))
    a.add_patch(Polygon([(0.6, -0.25), (0.6, 0.25), (0, 0)], closed=True, fc="none", ec="#1f1f1f", lw=1.4))
    a.plot([-0.1, 0, 0, 0.1], [0.32, 0.25, -0.25, -0.32], **k)
    a.text(0, -0.7, "雙向 TVS", ha="center", fontsize=9)
    fig.subplots_adjust(wspace=0.05, left=0, right=1, top=1, bottom=0)
    save(fig, "s_symbols")


def s_waves():
    """組合波:1.2/50 µs 開路電壓與 8/20 µs 短路電流(正規化)。"""
    fig, (a1, a2) = plt.subplots(1, 2, figsize=(7.2, 2.5))
    t = np.linspace(0, 100e-6, 4000)
    v = 1.037 * (np.exp(-t / 68.22e-6) - np.exp(-t / 0.4051e-6))
    a1.plot(t * 1e6, v, color=C[0], lw=1.7)
    a1.axhline(0.5, color="#999", lw=0.6, ls=":")
    a1.annotate("半峰值時間 50 µs", xy=(50, 0.5), xytext=(58, 0.72), fontsize=8,
                arrowprops=dict(arrowstyle="->", lw=0.7))
    a1.text(4, 1.03, "波前 1.2 µs", fontsize=8)
    a1.set_xlabel("時間 (µs)"); a1.set_ylabel("V / V_peak")
    a1.set_ylim(0, 1.15); a1.set_title("開路電壓 1.2/50 µs", fontsize=9)
    t2 = np.linspace(0, 60e-6, 3000)
    tau = 3.911e-6
    i = (t2 / (3 * tau)) ** 3 * np.exp(3 - t2 / tau)
    a2.plot(t2 * 1e6, i, color=C[1], lw=1.7, ls="--")
    a2.axhline(0.5, color="#999", lw=0.6, ls=":")
    a2.text(30, 0.55, "半峰值時間 20 µs", fontsize=8)
    a2.text(13, 1.03, "波前 8 µs", fontsize=8)
    a2.set_xlabel("時間 (µs)"); a2.set_ylabel("I / I_peak")
    a2.set_ylim(0, 1.15); a2.set_title("短路電流 8/20 µs", fontsize=9)
    fig.tight_layout(w_pad=2.5)
    save(fig, "s_waves")


def s_vi():
    """三種元件的 V-I 特性(正規化示意,橫軸為對數電流)。"""
    fig, ax = plt.subplots(figsize=(6.4, 2.9))
    i = np.logspace(-7, 4, 600)
    mov = (i / 1e-3) ** (1 / 22)
    tvs = np.where(i < 1e-3, 0.85 + 0.15 * (np.log10(i) + 7) / 4, 1.0) + 0.03 * i
    ax.semilogx(i, mov, color=C[0], lw=1.8, label="MOV:漸進導通,α ≈ 20~50")
    m = i <= 30
    ax.semilogx(i[m], tvs[m], color=C[1], lw=1.8, ls="--", label="TVS:轉折銳利,R_dyn 小")
    ax.semilogx([1e-7, 1e-4], [1.25, 1.25], color=C[2], lw=1.8, ls="-.", label="GDT:放電後電壓崩落")
    ax.semilogx([1e-4, 1e-3], [1.25, 0.35], color=C[2], lw=0.8, ls=":")
    ax.semilogx([1e-3, 0.5], [0.35, 0.35], color=C[2], lw=1.8, ls="-.")
    ax.semilogx([0.5, 1.5], [0.35, 0.08], color=C[2], lw=0.8, ls=":")
    ax.semilogx([1.5, 1e4], [0.08, 0.08], color=C[2], lw=1.8, ls="-.")
    ax.text(2e-3, 0.39, "輝光放電", fontsize=7.5, color=C[2])
    ax.text(5, 0.12, "電弧放電(10~30 V)", fontsize=7.5, color=C[2])
    ax.text(2e-7, 1.29, "未放電:絕緣電阻 > 1 GΩ", fontsize=7.5, color=C[2])
    ax.axvline(1e-3, color="#999", lw=0.6, ls=":")
    ax.text(1.15e-3, 0.62, "1 mA", fontsize=7.5, color="#666")
    ax.set_xlabel("電流 (A,對數)")
    ax.set_ylabel("電壓 / 標稱電壓")
    ax.set_ylim(0, 2.3)
    ax.legend(loc="upper left", frameon=False)
    save(fig, "s_vi")


def s_response():
    """同一個 1.2/50 µs 突波,箝位型與撬棍型元件兩端的電壓(示意)。"""
    fig, ax = plt.subplots(figsize=(6.4, 2.7))
    t = np.linspace(0, 8e-6, 4000)
    voc = 2000 * 1.037 * (np.exp(-t / 68.22e-6) - np.exp(-t / 0.4051e-6))
    rs = 2.0
    # MOV:I = 1 mA · (V/470)^22,以二分法解 V = Voc − I·Rs
    vm = np.zeros_like(t)
    for k, vo in enumerate(voc):
        lo, hi = 0.0, max(vo, 1.0)
        for _ in range(60):
            mid = (lo + hi) / 2
            if mid + rs * 1e-3 * (mid / 470) ** 22 > vo:
                hi = mid
            else:
                lo = mid
        vm[k] = lo
    # GDT:電壓上升率約 2 kV/µs 時,實際放電電壓遠高於直流放電電壓;放電後剩電弧電壓
    vg = voc.copy()
    fired = np.argmax(voc > 900)
    vg[fired:] = 20
    vg[fired:fired + 40] = np.linspace(900, 20, 40)
    ax.plot(t * 1e6, voc, color="#999", lw=1.0, ls="--", label="未加保護(開路電壓 2 kV)")
    ax.plot(t * 1e6, vm, color=C[0], lw=1.8, label="箝位型(MOV 470 V):壓在 Vc 附近")
    ax.plot(t * 1e6, vg, color=C[1], lw=1.6, ls="-.", label="撬棍型(GDT 230 V):先過衝,再崩落到電弧電壓")
    ax.set_xlabel("時間 (µs)")
    ax.set_ylabel("元件兩端電壓 (V)")
    ax.set_ylim(0, 2300)
    ax.set_xlim(0, 8)
    ax.legend(loc="upper right", frameon=False)
    save(fig, "s_response")


def s_ppp():
    """TVS 峰值脈衝功率與脈寬的關係(600 W 等級,示意)。"""
    fig, ax = plt.subplots(figsize=(5.6, 2.6))
    tp = np.logspace(-6, -2, 200)
    p = 600 * (tp / 1e-3) ** -0.5
    ax.loglog(tp * 1e6, p / 1e3, color=C[0], lw=1.8)
    ax.plot(1000, 0.6, "o", color=C[1], ms=4)
    ax.text(1150, 0.68, "標稱 600 W @ 10/1000 µs", fontsize=8, color=C[1])
    ax.plot(20, 600 * (20e-6 / 1e-3) ** -0.5 / 1e3, "o", color=C[1], ms=4)
    ax.text(24, 4.6, "8/20 µs 約可到 4 kW 等級", fontsize=8, color=C[1])
    ax.set_xlabel("脈寬 t_p (µs)")
    ax.set_ylabel("峰值脈衝功率 (kW)")
    save(fig, "s_ppp")


def _varistor(d, start, length, label, side="bottom"):
    """垂直向下的壓敏電阻:IEC 電阻 + 帶短尾的斜線。回傳下端座標。"""
    r = d.add(elm.ResistorIEC().down().at(start).length(length).label(label, loc=side))
    cx, cy = start[0], start[1] - length / 2
    d.add(elm.Line().at((cx - 0.55, cy - 0.6)).to((cx - 0.35, cy - 0.6)).linewidth(1.2))
    d.add(elm.Line().at((cx - 0.35, cy - 0.6)).to((cx + 0.35, cy + 0.6)).linewidth(1.2))
    return r.end


def s_circuits():
    """(a) 交流輸入的 MOV + GDT 配置、(b) 兩級保護(GDT − 去耦元件 − TVS)。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        H = 4.0  # L 與 N 之間的距離
        d.add(elm.Dot(open=True).label("L", loc="left"))
        d.add(elm.FuseIEC().right().label("F"))
        a = d.add(elm.Dot())
        d.add(elm.Line().right().length(2.4))
        c = d.add(elm.Dot())
        d.add(elm.Line().right().length(3.0))
        d.add(elm.Dot(open=True).label("至後級", loc="right"))
        d.add(elm.Dot(open=True).at((0, -H)).label("N", loc="left"))
        d.add(elm.Line().right().tox(a.center))
        b = d.add(elm.Dot())
        d.add(elm.Line().right().tox(c.center))
        e = d.add(elm.Dot())
        d.add(elm.Line().right().length(3.0))
        d.add(elm.Dot(open=True).label("至後級", loc="right"))
        _varistor(d, a.center, H, "MOV1", side="top")
        _varistor(d, c.center, H / 2, "MOV2", side="top")
        g = d.add(elm.Dot().at((c.center[0], c.center[1] - H / 2)))
        d.add(elm.ResistorIEC().up().at(e.center).to(g.center).label("MOV3", loc="bottom"))
        cy = e.center[1] + H / 4
        d.add(elm.Line().at((c.center[0] - 0.55, cy - 0.6)).to((c.center[0] - 0.35, cy - 0.6)).linewidth(1.2))
        d.add(elm.Line().at((c.center[0] - 0.35, cy - 0.6)).to((c.center[0] + 0.35, cy + 0.6)).linewidth(1.2))
        d.add(elm.SparkGap().right().at(g.center).length(1.8).label("GDT"))
        d.add(elm.Ground().label("PE", loc="right"))
    save_sd(d, "s_ac")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("輸入", loc="left"))
        d.add(elm.Line().right().length(0.8))
        a = d.add(elm.Dot())
        d.add(elm.SparkGap().down().label("GDT", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Inductor2(loops=3).right().at(a.center).length(2.2).label("去耦 L 或 R"))
        b = d.add(elm.Dot())
        d.add(elm.DiodeTVS().down().reverse().label("TVS", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Line().right().at(b.center).length(1.2))
        d.add(elm.Dot(open=True).label("受保護電路", loc="right"))
    save_sd(d, "s_dc")


def s_parts():
    parts.s_parts(save)


# ==================== 保險絲 ====================

def f_symbols():
    """保險絲(IEC、ANSI)與自恢復保險絲的符號。"""
    fig, axes = plt.subplots(1, 3, figsize=(5.4, 1.5))
    k = dict(color="#1f1f1f", lw=1.4, solid_capstyle="round")
    for a in axes:
        a.set_xlim(-1.2, 1.2); a.set_ylim(-0.75, 0.6); a.set_aspect("equal"); a.axis("off")
    a = axes[0]
    a.plot([-1.1, 1.1], [0, 0], **k)
    a.add_patch(Rectangle((-0.5, -0.18), 1.0, 0.36, fc="none", ec="#1f1f1f", lw=1.4))
    a.text(0, -0.7, "保險絲 (IEC)", ha="center", fontsize=9)
    a = axes[1]
    a.plot([-1.1, -0.5], [0, 0], **k); a.plot([0.5, 1.1], [0, 0], **k)
    x = np.linspace(-0.5, 0.5, 100)
    a.plot(x, 0.2 * np.sin(x * 2 * np.pi), **k)
    a.text(0, -0.7, "保險絲 (ANSI)", ha="center", fontsize=9)
    a = axes[2]
    a.plot([-1.1, -0.5], [0, 0], **k); a.plot([0.5, 1.1], [0, 0], **k)
    a.add_patch(Rectangle((-0.5, -0.18), 1.0, 0.36, fc="none", ec="#1f1f1f", lw=1.4))
    a.plot([-0.45, -0.25, 0.45], [-0.38, -0.38, 0.38], **k)
    a.text(0.55, 0.3, "+t°", fontsize=8.5)
    a.text(0, -0.7, "自恢復保險絲 (PPTC)", ha="center", fontsize=9)
    fig.subplots_adjust(wspace=0.05, left=0, right=1, top=1, bottom=0)
    save(fig, "f_symbols")


def f_tcc():
    """2 A 快斷與慢斷保險絲的時間-電流特性(示意)。"""
    fig, ax = plt.subplots(figsize=(6.0, 3.0))
    In = 2.0
    pts = {
        "F 2 A(快斷)": [(1.55, 3e4), (1.7, 3000), (2.1, 3), (2.75, 0.12), (4, 0.02), (10, 2e-3), (20, 6e-4)],
        "T 2 A(慢斷)": [(1.55, 3e4), (1.7, 5000), (2.1, 200), (2.75, 2.0), (4, 0.4), (10, 0.03), (20, 6e-3)],
    }
    for i, (lab, p) in enumerate(pts.items()):
        x = np.log10([q[0] for q in p]); y = np.log10([q[1] for q in p])
        xs = np.linspace(x[0], x[-1], 200)
        ys = np.interp(xs, x, y)
        ys = np.convolve(np.pad(ys, 6, mode="edge"), np.ones(13) / 13, mode="valid")
        ax.loglog(10 ** xs * In, 10 ** ys, color=C[i], ls=LS[i], lw=1.8, label=lab)
    ax.axvline(In, color="#999", lw=0.7, ls=":")
    ax.text(In * 1.03, 1e-3, "額定電流", fontsize=8, color="#666")
    ax.axhline(0.01, color="#bbb", lw=0.6, ls=":")
    ax.text(2.3, 0.013, "10 ms(半個 50 Hz 週期)", fontsize=7.5, color="#666")
    ax.set_xlim(1.6, 45)
    ax.set_xticks([2, 3, 4, 6, 10, 20, 40]); ax.set_xticklabels(["2", "3", "4", "6", "10", "20", "40"])
    ax.minorticks_off()
    ax.set_ylim(3e-4, 1e4)
    ax.set_xlabel("電流 (A)")
    ax.set_ylabel("熔斷時間 (s)")
    ax.legend(loc="upper right", frameon=False)
    save(fig, "f_tcc")


def f_arc():
    """交流短路時保險絲的動作過程:熔化、起弧、截斷(示意)。"""
    fig, ax = plt.subplots(figsize=(6.4, 2.8))
    t = np.linspace(0, 10e-3, 2000)
    ip = 1.0 * np.sin(2 * np.pi * 50 * t)
    tm, tc = 1.6e-3, 3.0e-3
    i = np.where(t < tm, ip, 0.0)
    im = np.sin(2 * np.pi * 50 * tm)
    m = (t >= tm) & (t < tc)
    i[m] = im * (1 - ((t[m] - tm) / (tc - tm)) ** 1.6)
    ax.plot(t * 1e3, ip, color="#999", lw=1.0, ls="--", label="預期短路電流(沒有保險絲時)")
    ax.plot(t * 1e3, i, color=C[1], lw=1.9, label="實際流過的電流")
    ax.axvspan(0, tm * 1e3, color=C[0], alpha=0.06)
    ax.axvspan(tm * 1e3, tc * 1e3, color=C[1], alpha=0.08)
    ax.text(tm * 500, -0.35, "熔化時間\n(pre-arcing)", ha="center", fontsize=8)
    ax.text((tm + tc) * 500, -0.35, "電弧時間", ha="center", fontsize=8, color=C[1])
    ax.annotate("截斷峰值", xy=(tm * 1e3, im), xytext=(4.2, 0.62), fontsize=8,
                arrowprops=dict(arrowstyle="->", lw=0.7))
    ax.set_xlabel("時間 (ms)")
    ax.set_ylabel("電流 / 預期峰值")
    ax.set_ylim(-0.6, 1.25)
    ax.set_xlim(0, 10)
    ax.legend(loc="upper right", frameon=False)
    save(fig, "f_arc")


def f_pptc():
    """PPTC:電阻隨溫度的變化,以及維持電流隨環境溫度的降額(示意)。"""
    fig, (a1, a2) = plt.subplots(1, 2, figsize=(7.2, 2.6))
    T = np.linspace(-20, 160, 400)
    r = 0.1 * (1 + 0.004 * (T - 25)) * (1 + 1e5 / (1 + np.exp(-(T - 125) / 2.5)))
    a1.semilogy(T, r, color=C[0], lw=1.8)
    a1.axvspan(115, 135, color=C[1], alpha=0.08)
    a1.text(70, 2e3, "動作區\n電阻跳升 4~5 個數量級", fontsize=8, color=C[1], ha="center")
    a1.set_xlabel("元件溫度 (°C)"); a1.set_ylabel("電阻 (Ω)")
    a1.set_title("電阻-溫度特性", fontsize=9)
    Ta = np.linspace(-40, 85, 200)
    h = 1 - 0.0085 * (Ta - 25)
    a2.plot(Ta, h * 100, color=C[1], lw=1.8, ls="--", label="維持電流 I_hold")
    a2.plot(Ta, h * 200, color=C[0], lw=1.8, label="動作電流 I_trip ≈ 2 × I_hold")
    a2.axvline(25, color="#999", lw=0.6, ls=":")
    a2.set_xlabel("環境溫度 (°C)"); a2.set_ylabel("相對 25 °C 的 I_hold (%)")
    a2.set_title("隨環境溫度降額", fontsize=9)
    a2.legend(loc="upper right", frameon=False, fontsize=7.5)
    fig.tight_layout(w_pad=2.5)
    save(fig, "f_pptc")


def f_circuits():
    """(a) 交流輸入的保險絲位置、(b) USB 埠的自恢復保險絲。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("L", loc="left"))
        d.add(elm.FuseIEC().right().label("F1  T 2A"))
        a = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.6))
        b = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.4))
        d.add(elm.Dot(open=True).label("至 EMI 濾波\n與整流", loc="right"))
        d.add(elm.Dot(open=True).at((0, -2.6)).label("N", loc="left"))
        d.add(elm.Line().right().tox(a.center))
        a2 = d.add(elm.Dot())
        d.add(elm.Line().right().tox(b.center))
        b2 = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.4))
        d.add(elm.Dot(open=True))
        _varistor(d, a.center, 2.6, "MOV", side="top")
        d.add(elm.Capacitor().down().at(b.center).to(b2.center).label("X 電容", loc="bottom"))
    save_sd(d, "f_ac")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("5 V", loc="left"))
        r = d.add(elm.ResistorIEC().right().label("PPTC", ofst=0.75))
        cx = (r.start[0] + r.end[0]) / 2
        d.add(elm.Line().at((cx - 0.55, -0.6)).to((cx - 0.35, -0.6)).linewidth(1.2))
        d.add(elm.Line().at((cx - 0.35, -0.6)).to((cx + 0.35, 0.6)).linewidth(1.2))
        n = d.add(elm.Dot().at(r.end))
        d.add(elm.Zener().down().reverse().label("TVS", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Line().right().at(n.center).length(1.8))
        m = d.add(elm.Dot())
        d.add(elm.Capacitor().down().label("C", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Line().right().at(m.center).length(1.0))
        d.add(elm.Dot(open=True).label("USB VBUS", loc="right"))
    save_sd(d, "f_usb")


# ==================== X / Y 電容 ====================

def x_parts():
    parts.x_parts(save)


def x_position():
    """X 電容跨在 L–N 之間,Y 電容從 L、N 接到 PE(機殼)。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        H = 4.0
        d.add(elm.Dot(open=True).label("L", loc="left"))
        d.add(elm.Line().right().length(2.0))
        a = d.add(elm.Dot())
        d.add(elm.Line().right().length(3.2))
        c = d.add(elm.Dot())
        d.add(elm.Line().right().length(2.6))
        d.add(elm.Dot(open=True).label("至後級", loc="right"))
        d.add(elm.Dot(open=True).at((0, -H)).label("N", loc="left"))
        d.add(elm.Line().right().tox(a.center))
        b = d.add(elm.Dot())
        d.add(elm.Line().right().tox(c.center))
        e = d.add(elm.Dot())
        d.add(elm.Line().right().length(2.6))
        d.add(elm.Dot(open=True).label("至後級", loc="right"))
        d.add(elm.Capacitor().down().at(a.center).to(b.center).label("$C_X$\n(L–N)", loc="bottom"))
        d.add(elm.Capacitor().down().at(c.center).length(H / 2).label("$C_{Y1}$", loc="bottom"))
        g = d.add(elm.Dot())
        d.add(elm.Capacitor().up().at(e.center).to(g.center).label("$C_{Y2}$", loc="bottom"))
        d.add(elm.Line().right().at(g.center).length(1.6))
        d.add(elm.Ground().label("PE / 機殼", loc="right"))
    save_sd(d, "x_position")


def _mcap(ax, x, y1, y2, color="#1f1f1f", label=None, lx=0.22):
    """matplotlib 畫垂直電容符號:兩塊極板在中點。"""
    m = (y1 + y2) / 2
    s = 1 if y1 > y2 else -1
    ax.plot([x, x], [y1, m + 0.07 * s], color=color, lw=1.2)
    ax.plot([x, x], [m - 0.07 * s, y2], color=color, lw=1.2)
    for yy in (m + 0.07, m - 0.07):
        ax.plot([x - 0.16, x + 0.16], [yy, yy], color=color, lw=1.6)
    if label:
        ax.text(x + lx, m, label, va="center", fontsize=8, color=color)


def _arrow(ax, x0, y0, x1, y1, color, ls="-"):
    ax.annotate("", xy=(x1, y1), xytext=(x0, y0),
                arrowprops=dict(arrowstyle="-|>", color=color, lw=1.3, ls=ls, mutation_scale=11))


def x_noise():
    """差模與共模雜訊的路徑,以及 X、Y 電容各自處理哪一種。"""
    fig, axs = plt.subplots(1, 2, figsize=(7.4, 2.9))
    yL, yN, yG = 2.0, 1.2, 0.0
    for ax, title in zip(axs, ["(a) 差模雜訊:L 去、N 回", "(b) 共模雜訊:L、N 同向,經大地回來"]):
        ax.set_xlim(-0.2, 6.4)
        ax.set_ylim(-0.75, 2.75)
        ax.axis("off")
        ax.set_title(title, fontsize=9.5, loc="left")
        ax.add_patch(FancyBboxPatch((0, 0.95), 1.15, 1.3, boxstyle="round,pad=0.02,rounding_size=0.05",
                                    fc="#f3f3f3", ec=C[0], lw=0.8))
        ax.text(0.57, 1.6, "開關\n電源", ha="center", va="center", fontsize=8.5, linespacing=1.2)
        ax.add_patch(FancyBboxPatch((5.1, 0.95), 1.15, 1.3, boxstyle="round,pad=0.02,rounding_size=0.05",
                                    fc="#f3f3f3", ec=C[0], lw=0.8))
        ax.text(5.67, 1.6, "電網側\n(LISN)", ha="center", va="center", fontsize=8.5, linespacing=1.2)
        for y, lab in ((yL, "L"), (yN, "N")):
            ax.plot([1.15, 5.1], [y, y], color=C[0], lw=1.2)
            ax.text(1.3, y + 0.08, lab, fontsize=8.5, va="bottom")
        ax.plot([-0.1, 6.3], [yG, yG], color=C[2], lw=2.2)
        ax.text(6.3, yG - 0.12, "大地 / PE", ha="right", va="top", fontsize=8, color=C[2])
    # 差模
    ax = axs[0]
    _arrow(ax, 2.0, yL + 0.18, 2.8, yL + 0.18, C[1])
    _arrow(ax, 4.6, yL + 0.18, 5.0, yL + 0.18, C[1])
    _arrow(ax, 5.0, yN - 0.18, 4.6, yN - 0.18, C[1])
    _arrow(ax, 2.8, yN - 0.18, 2.0, yN - 0.18, C[1])
    _mcap(ax, 3.6, yL, yN, label="$C_X$")
    _arrow(ax, 3.35, yL - 0.08, 3.35, yN + 0.1, C[1], ls="--")
    ax.text(3.2, 0.55, "X 電容在源頭附近\n把差模電流短路回去", ha="center", va="center", fontsize=8, color=C[1], linespacing=1.3)
    # 共模
    ax = axs[1]
    for y in (yL, yN):
        _arrow(ax, 2.0, y + 0.18, 2.8, y + 0.18, C[1])
        _arrow(ax, 4.3, y + 0.18, 4.9, y + 0.18, C[1])
    ax.plot([5.67, 5.67], [0.95, yG], color=C[0], lw=1.0, ls=":")
    _arrow(ax, 4.8, yG + 0.15, 3.9, yG + 0.15, C[1])
    _mcap(ax, 0.57, 0.95, yG, color=C[2], label="$C_p$", lx=0.2)
    ax.text(0.57, -0.42, "寄生電容\n(開關節點對散熱片)", ha="center", va="center", fontsize=7, color=C[2], linespacing=1.2)
    _mcap(ax, 2.7, yN, yG, label="$C_Y$")
    _mcap(ax, 3.5, yL, yG, label="$C_Y$")
    ax.text(1.75, -0.42, "Y 電容讓共模電流就近回到\n機殼,不必繞到電網側", ha="left", va="center", fontsize=8,
            color=C[1], linespacing=1.3)
    fig.subplots_adjust(wspace=0.08)
    save(fig, "x_noise")


def x_impedance():
    fig, ax = plt.subplots(figsize=(6.4, 2.9))
    f = np.logspace(4, 8.3, 600)
    w = 2 * np.pi * f
    items = [("X2 0.47 µF(ESR 20 mΩ, ESL 12 nH)", 0.47e-6, 0.02, 12e-9),
             ("Y 2.2 nF(ESR 0.2 Ω, ESL 6 nH)", 2.2e-9, 0.2, 6e-9)]
    ax.axvspan(150e3, 30e6, color="#efe6e1", lw=0)
    ax.text(2.1e6, 1.5e4, "傳導 EMI 量測頻段 150 kHz ~ 30 MHz", ha="center", fontsize=8, color=C[1])
    for i, (lab, Cv, esr, esl) in enumerate(items):
        z = np.abs(esr + 1j * (w * esl - 1 / (w * Cv)))
        ax.loglog(f, z, color=C[i], ls=LS[i], lw=1.6, label=lab)
        srf = 1 / (2 * np.pi * np.sqrt(esl * Cv))
        ax.plot(srf, esr, "v", color=C[i], ms=5)
        ax.text(srf, esr * 0.4, f"SRF ≈ {srf/1e6:.2g} MHz", ha="center", va="top", fontsize=7.5, color=C[i])
    ax.set_ylim(3e-3, 1e5)
    ax.set_xlabel("頻率 (Hz)")
    ax.set_ylabel("|Z| (Ω)")
    ax.legend(loc="lower left", frameon=False, fontsize=8)
    save(fig, "x_impedance")


def x_selfheal():
    """金屬化薄膜的自癒:擊穿點周圍的金屬層蒸發,缺陷被隔離。"""
    fig, axs = plt.subplots(1, 2, figsize=(7.0, 2.2))
    film, metal = "#f3e6a6", "#555555"
    for k, ax in enumerate(axs):
        ax.set_xlim(0, 4)
        ax.set_ylim(-0.55, 2.0)
        ax.axis("off")
        for j in range(3):
            y = j * 0.6
            ax.add_patch(Rectangle((0.2, y), 3.6, 0.5, fc=film, ec="#b9a95c", lw=0.6))
            if k == 0 or j == 0:
                ax.add_patch(Rectangle((0.2, y + 0.5), 3.6, 0.06, fc=metal, ec="none"))
            else:
                ax.add_patch(Rectangle((0.2, y + 0.5), 1.45, 0.06, fc=metal, ec="none"))
                ax.add_patch(Rectangle((2.35, y + 0.5), 1.45, 0.06, fc=metal, ec="none"))
    ax = axs[0]
    ax.plot([2.0, 1.92, 2.08, 1.95, 2.0], [1.16, 1.3, 1.42, 1.56, 1.7], color=C[1], lw=1.8)
    ax.plot(2.0, 1.43, marker=(8, 1, 0), ms=14, color=C[1])
    ax.text(2.0, -0.35, "(a) 薄膜上的缺陷點擊穿,電流集中在一點", ha="center", fontsize=8.5)
    ax.annotate("聚丙烯薄膜", xy=(3.3, 1.45), xytext=(3.8, 1.88), fontsize=7.5, ha="right", va="bottom",
                arrowprops=dict(arrowstyle="-", color="#777", lw=0.6))
    ax.annotate("蒸鍍金屬層\n(數十 nm)", xy=(0.5, 1.73), xytext=(0.2, 1.88), fontsize=7.5, va="bottom",
                arrowprops=dict(arrowstyle="-", color="#777", lw=0.6))
    ax = axs[1]
    ax.plot(2.0, 1.43, "o", ms=4, color="#3a2a1a")
    ax.annotate("金屬層蒸發的區域", xy=(2.0, 1.75), xytext=(2.6, 1.95), fontsize=7.5, color=C[1],
                arrowprops=dict(arrowstyle="-", color=C[1], lw=0.6))
    ax.text(2.0, -0.35, "(b) 周圍金屬層蒸發,缺陷點和電極斷開", ha="center", fontsize=8.5)
    fig.subplots_adjust(wspace=0.05)
    save(fig, "x_selfheal")


def x_discharge():
    fig, ax = plt.subplots(figsize=(6.4, 2.7))
    t = np.linspace(0, 3, 400)
    V0, Cv = 264 * np.sqrt(2), 1e-6
    for i, R in enumerate([470e3, 1e6, 2.2e6]):
        lab = f"R = {R/1e3:.0f} kΩ" if R < 1e6 else f"R = {R/1e6:.2g} MΩ"
        ax.plot(t, V0 * np.exp(-t / (R * Cv)), color=C[i], ls=LS[i], lw=1.6, label=lab + f"(τ = {R*Cv:.2g} s)")
    ax.axhline(60, color=C[1], lw=0.8, ls=":")
    ax.axvline(1, color="#999", lw=0.8, ls=":")
    ax.text(2.95, 66, "60 V", ha="right", fontsize=8, color=C[1])
    ax.text(1.03, 330, "拔插頭後 1 s", fontsize=8, color="#555")
    ax.set_xlabel("拔掉插頭後的時間 (s)")
    ax.set_ylabel("插頭兩腳電壓 (V)")
    ax.set_ylim(0, 400)
    ax.set_xlim(0, 3)
    ax.legend(loc="upper right", frameon=False, fontsize=8)
    save(fig, "x_discharge")


def _cmc(d, x0, yL, yN, length):
    """L、N 兩條線上的共模電感,中間兩條線代表共用磁芯,圓點標同名端。"""
    a = d.add(elm.Inductor2(loops=3).right().at((x0, yL)).length(length))
    b = d.add(elm.Inductor2(loops=3).right().at((x0, yN)).length(length))
    ym = (yL + yN) / 2
    for dy in (-0.08, 0.08):
        d.add(elm.Line().at((x0 + 0.3, ym + dy)).to((x0 + length - 0.3, ym + dy)).linewidth(1.2))
    d.add(elm.Dot(radius=0.07).at((x0 + 0.2, yL + 0.45)))
    d.add(elm.Dot(radius=0.07).at((x0 + 0.2, yN + 0.45)))
    d.add(elm.Label().at((x0 + length / 2, ym - 0.45)).label("共模電感"))
    return a.end, b.end


def x_filter():
    """(a) 兩級 EMI 濾波器、(b) 返馳式電源跨隔離的 Y 電容。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        H = 3.6
        d.add(elm.Dot(open=True).label("L", loc="left"))
        d.add(elm.FuseIEC().right().length(1.8).label("F"))
        a = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.6))
        b = d.add(elm.Dot())
        d.add(elm.Line().right().length(0.6))
        d.add(elm.Dot(open=True).at((0, -H)).label("N", loc="left"))
        d.add(elm.Line().right().tox(a.center))
        a2 = d.add(elm.Dot())
        d.add(elm.Line().right().tox(b.center))
        b2 = d.add(elm.Dot())
        d.add(elm.Line().right().length(0.6))
        d.add(elm.ResistorIEC().down().at(a.center).to(a2.center).label("$R_{dis}$", loc="bottom"))
        d.add(elm.Capacitor().down().at(b.center).to(b2.center).label("$C_{X1}$", loc="bottom"))
        x0 = b.center[0] + 0.6
        eL, eN = _cmc(d, x0, 0, -H, 2.4)
        d.add(elm.Line().right().at(eL).length(0.6))
        c = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.8))
        e = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.0))
        d.add(elm.Dot(open=True).label("至整流", loc="right"))
        d.add(elm.Line().right().at(eN).tox(c.center))
        c2 = d.add(elm.Dot())
        d.add(elm.Line().right().tox(e.center))
        e2 = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.0))
        d.add(elm.Dot(open=True))
        d.add(elm.Capacitor().down().at(c.center).to(c2.center).label("$C_{X2}$", loc="bottom"))
        d.add(elm.Capacitor().down().at(e.center).length(H / 2).label("$C_{Y1}$", loc="bottom"))
        g = d.add(elm.Dot())
        d.add(elm.Capacitor().up().at(e2.center).to(g.center).label("$C_{Y2}$", loc="bottom"))
        d.add(elm.Line().right().at(g.center).length(1.2))
        d.add(elm.Ground().label("PE", loc="right"))
    save_sd(d, "x_filter")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        T = d.add(elm.Transformer(t1=4, t2=4).anchor("p1").at((3.2, 0)))
        yB = -4.2
        d.add(elm.Dot(open=True).at((0, 0)).label("整流後\n直流 +", loc="left"))
        d.add(elm.Line().right().to(T.p1))
        d.add(elm.Capacitor(polar=True).down().at((1.0, 0)).to((1.0, yB)).label("$C_{bulk}$", loc="bottom"))
        d.add(elm.Dot().at((1.0, 0)))
        d.add(elm.Line().down().at(T.p2).length(0.4))
        d.add(elm.Switch().down().label("Q", loc="bottom"))
        d.add(elm.Line().down().toy(yB))
        pg = d.add(elm.Dot())
        d.add(elm.Line().left().tox(1.0))
        d.add(elm.Line().left().length(1.0))
        d.add(elm.Dot(open=True).label("直流 −", loc="left"))
        d.add(elm.Line().right().at(T.s1).length(0.4))
        d.add(elm.Diode().right())
        o = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.0))
        d.add(elm.Dot(open=True).label("$V_{out}$", loc="right"))
        d.add(elm.Capacitor(polar=True).down().at(o.center).toy(yB).label("$C_{out}$", loc="bottom"))
        sg_r = d.add(elm.Dot())
        d.add(elm.Line().down().at(T.s2).toy(yB))
        sg = d.add(elm.Dot())
        d.add(elm.Line().right().to(sg_r.center))
        d.add(elm.Line().right().at(sg_r.center).length(1.0))
        d.add(elm.Dot(open=True).label("輸出 −", loc="right"))
        y2 = yB - 1.2
        d.add(elm.Line().down().at(pg.center).toy(y2))
        d.add(elm.Capacitor().right().tox(sg.center[0]).label("$C_Y$(Y1)", loc="bottom"))
        d.add(elm.Line().up().toy(yB))
        xm = (T.p1[0] + T.s1[0]) / 2
        d.add(elm.Line().at((xm, 1.0)).to((xm, yB - 0.4)).linestyle("--").color("#8b3a1e").linewidth(1.0))
        d.add(elm.Label().at((xm, 1.3)).label("隔離", color="#8b3a1e"))
    save_sd(d, "x_flyback")


# ==================== 光耦合器 ====================

def o_parts():
    parts.o_parts(save)


def o_symbols():
    """電晶體輸出、有基極腳的電晶體輸出、光 TRIAC 輸出。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        o1 = d.add(elm.Optocoupler().label("電晶體輸出", loc="bottom", ofst=0.5))
        o2 = d.add(elm.Optocoupler(base=True).at((4.2, 0)).label("有基極腳", loc="bottom", ofst=0.5))
        # 光 TRIAC:LED + TRIAC + 箭號 + 外框
        x0 = 8.6
        d.add(elm.Diode().down().at((x0, 0)).length(1.5))
        d.add(elm.Triac().down().at((x0 + 2.4, 0)).length(1.5))
        for dy in (-0.55, -0.95):
            d.add(elm.Arrow().at((x0 + 0.5, dy)).to((x0 + 1.5, dy)).linewidth(1.0))
        d.add(elm.Line().at((x0 - 0.55, 0.35)).to((x0 + 3.1, 0.35)))
        d.add(elm.Line().at((x0 + 3.1, 0.35)).to((x0 + 3.1, -1.85)))
        d.add(elm.Line().at((x0 + 3.1, -1.85)).to((x0 - 0.55, -1.85)))
        d.add(elm.Line().at((x0 - 0.55, -1.85)).to((x0 - 0.55, 0.35)))
        d.add(elm.Label().at((x0 + 1.25, -2.35)).label("光 TRIAC 輸出"))
    save_sd(d, "o_symbols")


def o_structure():
    """光耦合器剖面(對向式):LED 晶片與光電晶體晶片面對面,中間是透明絕緣。"""
    fig, ax = plt.subplots(figsize=(6.2, 2.7))
    ax.set_xlim(0, 10)
    ax.set_ylim(0, 4.6)
    ax.axis("off")
    ax.add_patch(FancyBboxPatch((1.0, 0.4), 8.0, 3.8, boxstyle="round,pad=0,rounding_size=0.2",
                                fc="#3a3a3a", ec=C[0], lw=0.8))
    ax.add_patch(Rectangle((2.8, 1.25), 4.4, 2.1, fc="#e9f1f4", ec="#9fb8c2", lw=0.8))
    # 上方導線架與 LED、下方導線架與光電晶體
    ax.add_patch(Rectangle((0.2, 3.35), 5.4, 0.22, fc=METAL_C, ec=C[0], lw=0.6))
    ax.add_patch(Rectangle((4.4, 1.03), 5.4, 0.22, fc=METAL_C, ec=C[0], lw=0.6))
    ax.add_patch(Rectangle((4.3, 3.0), 0.9, 0.35, fc="#8b3a1e", ec=C[0], lw=0.6))
    ax.add_patch(Rectangle((4.6, 1.25), 1.3, 0.3, fc="#5b6b8a", ec=C[0], lw=0.6))
    for dx in (-0.25, 0.1, 0.45):
        ax.annotate("", xy=(4.95 + dx, 1.62), xytext=(4.75 + dx, 2.92),
                    arrowprops=dict(arrowstyle="-|>", color=C[1], lw=1.0, mutation_scale=9))
    ax.annotate("", xy=(7.6, 3.0), xytext=(7.6, 1.6), arrowprops=dict(arrowstyle="<->", color=C[0], lw=0.8))
    ax.text(7.75, 2.3, "隔離距離\n(DTI)", fontsize=8, va="center", color="#f2f2f2", linespacing=1.2)
    lab = dict(fontsize=8, arrowprops=dict(arrowstyle="-", color="#777", lw=0.6))
    ax.annotate("LED 晶片(紅外線)", xy=(4.7, 3.2), xytext=(0.0, 4.45), **lab)
    ax.annotate("光電晶體晶片", xy=(5.3, 1.35), xytext=(6.4, 0.05), **lab)
    ax.annotate("透明絕緣膠", xy=(3.2, 2.2), xytext=(2.3, 0.05), **lab)
    ax.annotate("輸入側導線架", xy=(0.6, 3.4), xytext=(0.0, 0.05), **lab)
    ax.annotate("黑色環氧樹脂(擋外部光)", xy=(8.6, 3.9), xytext=(6.3, 4.45), **lab)
    ax.text(8.0, 0.65, "輸出側導線架", fontsize=7.5, color="#ddd", ha="center")
    save(fig, "o_structure")


METAL_C = "#c9cdd1"


def o_ctr():
    fig, axs = plt.subplots(1, 2, figsize=(7.0, 2.7))
    If = np.logspace(-1, 1.7, 300)
    ctr = 1.0 / (1 + (0.9 / If) ** 1.1) / (1 + (If / 40) ** 0.9)
    ctr /= ctr[np.argmin(np.abs(If - 5))]
    ax = axs[0]
    ax.semilogx(If, ctr, color=C[0], lw=1.7)
    ax.set_xlabel("順向電流 $I_F$ (mA)")
    ax.set_ylabel("相對 CTR($I_F$ = 5 mA 為 1)")
    ax.set_ylim(0, 1.3)
    ax.set_title("(a) CTR 與 $I_F$", fontsize=9.5, loc="left")
    T = np.linspace(-40, 100, 200)
    ax = axs[1]
    ct = 1 - 3e-5 * (T - 15) ** 2 - 4e-5 * np.maximum(T - 15, 0) ** 2
    ax.plot(T, ct / (1 - 3e-5 * 100 - 4e-5 * 100), color=C[0], lw=1.7)
    ax.set_xlabel("環境溫度 (°C)")
    ax.set_ylabel("相對 CTR(25 °C 為 1)")
    ax.set_ylim(0.4, 1.2)
    ax.set_title("(b) CTR 與溫度", fontsize=9.5, loc="left")
    fig.subplots_adjust(wspace=0.38)
    save(fig, "o_ctr")


def o_aging():
    fig, ax = plt.subplots(figsize=(6.0, 2.5))
    t = np.logspace(1, 5, 300)
    for i, (lab, k) in enumerate([("$I_F$ = 5 mA, 40 °C", 0.012), ("$I_F$ = 10 mA, 70 °C", 0.04),
                                   ("$I_F$ = 20 mA, 100 °C", 0.11)]):
        ax.semilogx(t, 100 * (1 - k * np.log10(t / 10) ** 1.6), color=C[i], ls=LS[i], lw=1.6, label=lab)
    ax.axvline(8760 * 10, color="#999", lw=0.8, ls=":")
    ax.text(8760 * 10 * 0.9, 52, "約 10 年", ha="right", fontsize=8, color="#555")
    ax.set_xlabel("通電時間 (h)")
    ax.set_ylabel("CTR 相對初始值 (%)")
    ax.set_ylim(50, 105)
    ax.legend(loc="lower left", frameon=False, fontsize=8)
    save(fig, "o_aging")


def o_speed():
    fig, axs = plt.subplots(1, 2, figsize=(7.2, 2.6), gridspec_kw=dict(width_ratios=[1.25, 1]))
    ax = axs[0]
    t = np.linspace(0, 100, 1000)
    vin = ((t > 10) & (t < 55)).astype(float)
    tau_r, tau_f, td = 3.0, 9.0, 2.0
    vo = np.ones_like(t)
    on = (t > 10 + td) & (t < 55 + td)
    vo[on] = np.exp(-(t[on] - 10 - td) / tau_r)
    off = t >= 55 + td
    vo[off] = 1 - (1 - np.exp(-(55 - 10) / tau_r)) * np.exp(-(t[off] - 55 - td) / tau_f)
    ax.plot(t, vin * 0.8 + 1.4, color=C[1], lw=1.4)
    ax.plot(t, vo, color=C[0], lw=1.6)
    ax.text(60, 2.0, "輸入 $I_F$", fontsize=8, color=C[1])
    ax.text(2, 1.08, "輸出 $V_{CE}$(上拉)", fontsize=8)
    ax.annotate("", xy=(55, -0.12), xytext=(85, -0.12), arrowprops=dict(arrowstyle="<->", lw=0.7, color="#555"))
    ax.text(70, -0.2, "關斷慢", ha="center", va="top", fontsize=8, color="#555")
    ax.set_ylim(-0.55, 2.35)
    ax.set_xticks([])
    ax.set_yticks([])
    ax.set_xlabel("時間")
    ax.set_title("(a) 開關波形(示意)", fontsize=9.5, loc="left")
    for sp in ("top", "right", "left"):
        ax.spines[sp].set_visible(False)
    ax = axs[1]
    RL = np.logspace(2, 4.3, 100)
    ax.loglog(RL / 1e3, 0.004 * RL, color=C[0], lw=1.6, label="下降時間 $t_f$")
    ax.loglog(RL / 1e3, 0.0016 * RL + 1.5, color=C[1], ls="--", lw=1.6, label="上升時間 $t_r$")
    ax.set_xlabel("負載電阻 $R_L$ (kΩ)")
    ax.set_ylabel("時間 (µs)")
    ax.set_title("(b) 速度與 $R_L$(示意)", fontsize=9.5, loc="left")
    ax.legend(loc="upper left", frameon=False, fontsize=8)
    fig.subplots_adjust(wspace=0.32)
    save(fig, "o_speed")


def o_circuits():
    """(a) 24 V 數位輸入隔離、(b) TL431 + 光耦合器的回授。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("24 V 輸入", loc="left"))
        d.add(elm.ResistorIEC().right().label("4.7 kΩ"))
        d.add(elm.Line().right().length(0.9))
        a = d.add(elm.Dot())
        o = d.add(elm.Optocoupler().anchor("anode").at((a.center[0] + 1.7, a.center[1])))
        d.add(elm.Line().at(a.center).to(o.anode))
        d.add(elm.Diode().down().reverse().at(a.center).toy(o.cathode).label("反向\n保護", loc="bottom"))
        b = d.add(elm.Dot().at((a.center[0], o.cathode[1])))
        d.add(elm.Line().at(b.center).to(o.cathode))
        d.add(elm.Line().left().at(b.center).tox(0))
        d.add(elm.Dot(open=True).label("COM", loc="left"))
        d.add(elm.Line().up().at(o.collector).length(0.6))
        c = d.add(elm.Dot())
        d.add(elm.ResistorIEC().up().label("$R_L$ 4.7 kΩ", loc="bottom"))
        d.add(elm.Vdd().label("3.3 V"))
        d.add(elm.Line().right().at(c.center).length(1.4))
        d.add(elm.Dot(open=True).label("MCU", loc="right"))
        d.add(elm.Line().down().at(o.emitter).length(0.5))
        d.add(elm.Ground())
    save_sd(d, "o_input")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("$V_{out}$", loc="left"))
        d.add(elm.Line().right().length(1.0))
        top = d.add(elm.Dot())
        d.add(elm.ResistorIEC().right().length(1.8).label("$R_{LED}$"))
        n1 = d.add(elm.Dot())
        o = d.add(elm.Optocoupler().anchor("anode").at((n1.center[0] + 1.6, n1.center[1])))
        d.add(elm.Line().at(n1.center).to(o.anode))
        d.add(elm.ResistorIEC().down().at(n1.center).toy(o.cathode).label("$R_{bias}$", loc="bottom"))
        n2 = d.add(elm.Dot())
        d.add(elm.Line().at(n2.center).to(o.cathode))
        d.add(elm.Line().down().at(n2.center).length(0.6))
        k = d.add(elm.Zener().down().reverse().label("TL431", loc="bottom", ofst=0.6))
        g = d.add(elm.Dot())
        d.add(elm.Line().left().tox(top.center[0]))
        gb = d.add(elm.Dot())
        d.add(elm.Ground())
        d.add(elm.ResistorIEC().down().at(top.center).length(2.4).label("$R_1$", loc="bottom"))
        r = d.add(elm.Dot())
        d.add(elm.ResistorIEC().down().toy(gb.center).label("$R_2$", loc="bottom"))
        ky = (k.start[1] + k.end[1]) / 2
        d.add(elm.Line().right().at(r.center).tox(k.start[0] - 0.35))
        d.add(elm.Line().at((k.start[0] - 0.35, r.center[1])).to((k.start[0] - 0.35, ky)))
        d.add(elm.Line().at((k.start[0] - 0.35, ky)).to((k.start[0] - 0.12, ky)))
        d.add(elm.Line().up().at(o.collector).length(0.6))
        d.add(elm.Dot(open=True).label("控制 IC 的 FB 腳", loc="right"))
        d.add(elm.Line().down().at(o.emitter).length(0.5))
        d.add(elm.Ground().label("一次側地", loc="right"))
    save_sd(d, "o_fb")


# ==================== 變壓器 ====================

def t_parts():
    parts.t_parts(save)


def t_symbols():
    """空心、鐵芯(含同名端圓點)、兩組次級。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        y = -1.05
        d.add(elm.Transformer(t1=4, t2=4, core=False).at((0, 0)))
        d.add(elm.Label().at((0.5, y)).label("空心"))
        t = d.add(elm.Transformer(t1=4, t2=4).at((3.0, 0)))
        d.add(elm.Dot(radius=0.08).at((t.p1[0] + 0.3, t.p1[1] + 0.15)))
        d.add(elm.Dot(radius=0.08).at((t.s1[0] - 0.3, t.s1[1] + 0.15)))
        d.add(elm.Label().at((3.5, y)).label("鐵芯,圓點為同名端"))
        t3 = d.add(elm.Transformer(t1=4, t2=[3, 3]).at((7.0, 0)))
        d.add(elm.Label().at((7.5, y)).label("兩組次級"))
    save_sd(d, "t_symbols")

def t_model():
    """變壓器等效電路:繞組電阻、漏感、激磁電感、鐵損電阻,中間是理想變壓器。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=1.6)
        d.add(elm.Dot(open=True))
        d.add(elm.ResistorIEC().right().label("$R_1$"))
        d.add(elm.Inductor2(loops=3).right().label("$L_{lk1}$"))
        a = d.add(elm.Dot())
        d.add(elm.Line().right().length(2.0))
        b = d.add(elm.Dot())
        T = d.add(elm.Transformer(t1=4, t2=4).anchor("p1").at((b.center[0] + 1.4, b.center[1])))
        d.add(elm.Line().at(b.center).to(T.p1))
        yb = T.p2[1]
        d.add(elm.Inductor2(loops=3).down().at(a.center).toy(yb).label("$L_m$", loc="bottom"))
        a2 = d.add(elm.Dot())
        d.add(elm.ResistorIEC().down().at(b.center).toy(yb).label("$R_c$", loc="top"))
        b2 = d.add(elm.Dot())
        d.add(elm.Line().left().at(a2.center).length(3.2))
        d.add(elm.Dot(open=True))
        d.add(elm.Line().at(a2.center).to(b2.center))
        d.add(elm.Line().at(b2.center).to(T.p2))
        d.add(elm.Label().at(((T.p1[0] + T.s1[0]) / 2, T.p2[1] - 0.5)).label("理想 $N_1 : N_2$"))
        d.add(elm.Inductor2(loops=3).right().at(T.s1).label("$L_{lk2}$"))
        d.add(elm.ResistorIEC().right().label("$R_2$"))
        d.add(elm.Dot(open=True))
        d.add(elm.Line().right().at(T.s2).tox(d.here[0]))
        d.add(elm.Dot(open=True))
    save_sd(d, "t_model")


def t_bh():
    fig, axs = plt.subplots(1, 2, figsize=(7.2, 2.7))
    ax = axs[0]
    H = np.linspace(-1, 1, 400)
    Bs = 1.7
    for sgn, ls in ((1, "-"), (-1, "-")):
        ax.plot(H, Bs * np.tanh(4 * (H + sgn * 0.08)), color=C[0], lw=1.6)
    ax.axhline(Bs, color=C[1], lw=0.8, ls="--")
    ax.text(-0.95, Bs + 0.08, "飽和 $B_{sat}$", fontsize=8, color=C[1])
    ax.axhline(0, color="#999", lw=0.6)
    ax.axvline(0, color="#999", lw=0.6)
    ax.set_xlabel("磁場強度 H(∝ 激磁電流)")
    ax.set_ylabel("磁通密度 B (T)")
    ax.set_ylim(-2.1, 2.1)
    ax.set_xticks([])
    ax.set_title("(a) 矽鋼片的 B-H 曲線(示意)", fontsize=9.5, loc="left")
    ax = axs[1]
    t = np.linspace(0, 2, 600)
    for i, (Bp, lab) in enumerate([(1.35, "正常:峰值磁通 1.35 T"), (1.62, "磁通增加 20%:進入飽和")]):
        B = Bp * np.sin(2 * np.pi * t)
        Hm = 0.08 * B + 0.0006 * np.sinh(5.0 * B)
        ax.plot(t, Hm, color=C[i], ls=LS[i], lw=1.6, label=lab)
    ax.set_xlabel("時間(週期)")
    ax.set_ylabel("激磁電流(相對)")
    ax.set_yticks([])
    ax.legend(loc="upper right", frameon=False, fontsize=7.5)
    ax.set_ylim(-1.3, 1.9)
    ax.set_title("(b) 激磁電流波形", fontsize=9.5, loc="left")
    fig.subplots_adjust(wspace=0.3)
    save(fig, "t_bh")


def t_winding():
    """繞線窗剖面:一般繞法與三明治繞法。"""
    fig, axs = plt.subplots(1, 2, figsize=(7.0, 2.6))
    cols = {"P": "#b8732e", "S": "#2c5aa0", "T": "#f2d64b"}
    names = {"P": "一次側", "S": "二次側"}
    for ax, order, title in ((axs[0], ["P", "T", "S"], "(a) 一般繞法:P → S"),
                             (axs[1], ["P", "T", "S", "T", "P"], "(b) 三明治繞法:½P → S → ½P")):
        ax.set_xlim(0, 5)
        ax.set_ylim(-0.6, 3.3)
        ax.axis("off")
        ax.set_title(title, fontsize=9.5, loc="left")
        ax.add_patch(Rectangle((0.2, 0), 0.8, 3.0, fc=FERRITE_C, ec=C[0], lw=0.6))
        ax.add_patch(Rectangle((4.2, 0), 0.6, 3.0, fc=FERRITE_C, ec=C[0], lw=0.6))
        ax.add_patch(Rectangle((1.0, 0), 3.2, 0.12, fc=FERRITE_C, ec="none"))
        ax.add_patch(Rectangle((1.0, 2.88), 3.2, 0.12, fc=FERRITE_C, ec="none"))
        ax.add_patch(Rectangle((1.05, 0.15), 0.1, 2.7, fc="#e9e2cf", ec=C[0], lw=0.5))
        x = 1.18
        widths = {"P": 0.55 if len(order) == 3 else 0.3, "S": 0.55, "T": 0.07}
        for k in order:
            w = widths[k]
            if k == "T":
                ax.add_patch(Rectangle((x, 0.15), w, 2.7, fc=cols["T"], ec=C[0], lw=0.4))
            else:
                ax.add_patch(Rectangle((x, 0.15), 0.18, 2.7, fc="#f0ead8", ec="none"))
                ax.add_patch(Rectangle((x + w - 0.0, 0.15), 0.0, 2.7, fc="none", ec="none"))
                ax.add_patch(Rectangle((x, 0.45), w, 2.1, fc=cols[k], ec=C[0], lw=0.4, alpha=0.85))
                ax.text(x + w / 2, 1.5, names[k], rotation=90, ha="center", va="center", fontsize=7.5, color="white")
            x += w + 0.02
        ax.text(0.6, -0.3, "中柱", ha="center", fontsize=7.5)
        ax.text(2.6, -0.3, "線架、擋牆與層間絕緣膠帶(黃)", ha="center", fontsize=7.5)
    axs[0].annotate("擋牆膠帶\n(拉開爬電距離)", xy=(1.3, 0.3), xytext=(2.9, 0.9), fontsize=7.5,
                    arrowprops=dict(arrowstyle="-", color="#777", lw=0.6))
    fig.subplots_adjust(wspace=0.08)
    save(fig, "t_winding")


FERRITE_C = "#5a5a5a"


def t_flyback_wave():
    fig, ax = plt.subplots(figsize=(6.4, 2.6))
    T = 10.0
    t = np.linspace(0, 2 * T, 2000)
    Vin, Vor = 375, 100
    v = np.zeros_like(t)
    for k in range(2):
        t0 = k * T
        on = (t >= t0) & (t < t0 + 4)
        off = (t >= t0 + 4) & (t < t0 + 8.5)
        dead = (t >= t0 + 8.5) & (t < t0 + T)
        v[on] = 5
        tt = t[off] - (t0 + 4)
        v[off] = Vin + Vor + 170 * np.exp(-tt / 0.35) * np.cos(2 * np.pi * tt / 0.5)
        td = t[dead] - (t0 + 8.5)
        v[dead] = Vin + Vor * np.cos(2 * np.pi * td / 2.6) * np.exp(-td / 3)
    ax.plot(t, v, color=C[0], lw=1.3)
    ax.axhline(Vin, color="#999", lw=0.8, ls=":")
    ax.axhline(Vin + Vor, color="#999", lw=0.8, ls=":")
    ax.text(0.2, Vin + 8, "$V_{in}$ = 375 V", fontsize=8, color="#555")
    ax.text(0.2, Vin + Vor + 8, "$V_{in}$ + $V_{OR}$ = 475 V", fontsize=8, color="#555")
    ax.annotate("漏感造成的尖峰", xy=(4.15, 640), xytext=(5.3, 690), fontsize=8, color=C[1],
                arrowprops=dict(arrowstyle="-", color=C[1], lw=0.7))
    ax.text(2, 40, "MOSFET 導通", ha="center", fontsize=8)
    ax.text(6.2, 530, "二次側導通", ha="center", fontsize=8)
    ax.set_ylim(0, 760)
    ax.set_xlim(0, 20)
    ax.set_xticks([])
    ax.set_xlabel("時間")
    ax.set_ylabel("$V_{DS}$ (V)")
    save(fig, "t_flyback_wave")


def t_rect():
    """電容輸入型整流:變壓器電流是窄而高的脈衝。"""
    fig, ax = plt.subplots(figsize=(6.4, 2.5))
    t = np.linspace(0, 2, 2000)
    ph = (t * 360) % 180                       # 每半週的相位(度)
    vs = np.abs(np.sin(2 * np.pi * t)) * 17
    a1, a2 = 62.0, 90.0                        # 導通區間
    vpk, vmin = 17 - 1.4, 17 * np.sin(np.radians(a1)) - 1.4
    vc = np.where((ph >= a1) & (ph <= a2), vs - 1.4,
                  np.where(ph > a2, vpk - (vpk - vmin) * (ph - a2) / (180 - a2 + a1),
                           vpk - (vpk - vmin) * (ph + 180 - a2) / (180 - a2 + a1)))
    i = np.where((ph >= a1) & (ph <= a2 + 6), np.sin(np.pi * (ph - a1) / (a2 + 6 - a1)), 0)
    ax.plot(t, vs, color="#999", lw=0.9, ls=":", label="整流前 |v|")
    ax.plot(t, vc, color=C[0], lw=1.5, label="電容電壓")
    ax2 = ax.twinx()
    ax2.fill_between(t, 0, i, color=C[1], alpha=0.35, lw=0)
    ax2.plot(t, i, color=C[1], lw=1.0, label="變壓器電流")
    ax2.set_ylim(0, 2.4)
    ax2.set_yticks([])
    ax.set_ylim(0, 22)
    ax.set_xticks([0, 0.5, 1, 1.5, 2])
    ax.set_xticklabels(["0", "½", "1", "1½", "2"])
    ax.set_xlabel("時間(電網週期)")
    ax.set_ylabel("電壓 (V)")
    ax.text(0.27, 3.0, "電流只在峰值附近流,\n脈衝窄、峰值高", fontsize=8, color=C[1])
    h1, l1 = ax.get_legend_handles_labels()
    h2, l2 = ax2.get_legend_handles_labels()
    ax.legend(h1 + h2, l1 + l2, loc="upper right", frameon=False, fontsize=7.5, ncol=3)
    save(fig, "t_rect")

def t_circuits():
    """(a) 工頻變壓器 + 橋式整流、(b) 比流器加負載電阻。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        T = d.add(elm.Transformer(t1=4, t2=4).label("230 V : 12 V", loc="top", ofst=0.3))
        d.add(elm.Line().left().at(T.p1).length(0.8))
        d.add(elm.Dot(open=True).label("L", loc="left"))
        d.add(elm.Line().left().at(T.p2).length(0.8))
        d.add(elm.Dot(open=True).label("N", loc="left"))
        R = d.add(elm.Rectifier().anchor("W").at((T.s1[0] + 1.8, (T.s1[1] + T.s2[1]) / 2)))
        d.add(elm.Line().at(T.s1).to((R.N[0], T.s1[1])))
        d.add(elm.Line().at((R.N[0], T.s1[1])).to(R.N))
        d.add(elm.Line().at(T.s2).to((R.S[0], T.s2[1])))
        d.add(elm.Line().at((R.S[0], T.s2[1])).to(R.S))
        top = R.E[1] + 1.3
        d.add(elm.Line().at(R.E).to((R.E[0], top)))
        d.add(elm.Line().right().at((R.E[0], top)).length(1.2))
        c = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.0))
        d.add(elm.Dot(open=True).label("DC 約 15 V", loc="right"))
        bot = R.W[1] - 1.3 - 1.6
        d.add(elm.Capacitor(polar=True).down().at(c.center).toy(bot).label("C", loc="bottom"))
        g = d.add(elm.Dot())
        d.add(elm.Line().left().tox(R.W[0] - 0.4))
        d.add(elm.Line().up().toy(R.W[1]))
        d.add(elm.Line().right().to(R.W))
        d.add(elm.Line().right().at(g.center).length(1.0))
        d.add(elm.Dot(open=True))
    save_sd(d, "t_psu")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        T = d.add(elm.Transformer(t1=1, t2=8))
        d.add(elm.Line().left().at(T.p1).length(1.0))
        d.add(elm.Dot(open=True).label("$I_p$", loc="left"))
        d.add(elm.Line().left().at(T.p2).length(1.0))
        d.add(elm.Dot(open=True))
        d.add(elm.Line().right().at(T.s1).length(1.0))
        a = d.add(elm.Dot())
        d.add(elm.ResistorIEC().down().toy(T.s2[1]).label("$R_b$ 負載電阻", loc="bottom"))
        b = d.add(elm.Dot())
        d.add(elm.Line().left().to(T.s2))
        d.add(elm.Line().right().at(a.center).length(1.2))
        d.add(elm.Dot(open=True).label("$V_{out}$", loc="right"))
        d.add(elm.Line().right().at(b.center).length(1.2))
        d.add(elm.Dot(open=True))
        d.add(elm.Label().at(((T.p1[0] + T.s1[0]) / 2, T.s1[1] + 0.45)).label("1 : N"))
    save_sd(d, "t_ct")


# ==================== 二極體 ====================

def d_parts():
    parts.d_parts(save)


def d_symbols():
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=1.8)
        items = [(elm.Diode, "一般"), (elm.Zener, "齊納"), (elm.Schottky, "蕭特基"), (elm.LED, "LED"),
                 (elm.Photodiode, "光二極體"), (elm.Varactor, "變容二極體")]
        for i, (E, lab) in enumerate(items):
            e = d.add(E().right().at((i * 2.6, 0)))
            d.add(elm.Label().at((i * 2.6 + 0.9, -0.85)).label(lab))
        d.add(elm.Label().at((0.0, 0.55)).label("A", fontsize=9))
        d.add(elm.Label().at((1.8, 0.55)).label("K", fontsize=9))
    save_sd(d, "d_symbols")


def d_pn():
    """PN 接面:無偏壓、順偏、逆偏時空乏區的寬度。"""
    fig, axs = plt.subplots(1, 3, figsize=(7.4, 1.9))
    for ax, (title, wd, note) in zip(axs, [("(a) 無偏壓", 0.5, "內建電位約 0.7 V"),
                                           ("(b) 順向偏壓", 0.18, "空乏區變窄,電流流通"),
                                           ("(c) 逆向偏壓", 1.0, "空乏區變寬,幾乎不導電")]):
        ax.set_xlim(0, 4)
        ax.set_ylim(-0.7, 1.4)
        ax.axis("off")
        ax.set_title(title, fontsize=9, loc="left")
        ax.add_patch(Rectangle((0.2, 0), 1.8 - wd / 2, 1, fc="#f1d7c9", ec="none"))
        ax.add_patch(Rectangle((2.0 + wd / 2, 0), 1.8 - wd / 2, 1, fc="#d5dfee", ec="none"))
        ax.add_patch(Rectangle((2.0 - wd / 2, 0), wd, 1, fc="white", ec="#999", lw=0.6, ls="--"))
        ax.add_patch(Rectangle((0.2, 0), 3.6, 1, fc="none", ec=C[0], lw=0.8))
        ax.text(0.6, 0.5, "P", fontsize=11, ha="center", va="center", color=C[1])
        ax.text(3.4, 0.5, "N", fontsize=11, ha="center", va="center", color="#2c5aa0")
        ax.text(2.0, -0.3, note, ha="center", fontsize=7.5)
        pr = np.linspace(0.9, 2.0 - wd / 2 - 0.12, 4)
        nr = np.linspace(2.0 + wd / 2 + 0.12, 3.1, 4)
        for k in range(4):
            ax.plot(pr[k], 0.25 + 0.5 * (k % 2), "o", ms=3, mfc="white", mec=C[1], mew=0.8)
            ax.plot(nr[k], 0.25 + 0.5 * (k % 2), "o", ms=3, color="#2c5aa0")
    save(fig, "d_pn")


def d_iv():
    fig, axs = plt.subplots(1, 2, figsize=(7.2, 2.8))
    ax = axs[0]
    V = np.linspace(0, 1.3, 400)
    for i, (lab, Is, n, Rs) in enumerate([("矽整流 (1N4007)", 5e-9, 1.9, 0.03), ("蕭特基 (SS34)", 5e-6, 1.2, 0.03)]):
        I = np.zeros_like(V)
        for k, v in enumerate(V):
            lo, hi = 0, 10
            for _ in range(60):
                mid = (lo + hi) / 2
                if Is * (np.exp((v - mid * Rs) / (n * 0.02585)) - 1) > mid:
                    lo = mid
                else:
                    hi = mid
            I[k] = lo
        ax.plot(V, I, color=C[i], ls=LS[i], lw=1.7, label=lab)
    ax.set_xlabel("順向電壓 $V_F$ (V)")
    ax.set_ylabel("順向電流 $I_F$ (A)")
    ax.set_ylim(0, 3.2)
    ax.text(0.56, 2.7, "蕭特基\n(SS34)", fontsize=8, color=C[1])
    ax.text(1.1, 1.2, "矽整流\n(1N4007)", fontsize=8, color=C[0])
    ax.set_xlim(0, 1.45)
    ax.set_title("(a) 順向特性", fontsize=9.5, loc="left")
    ax = axs[1]
    v = np.linspace(-6, 1.0, 800)
    i = np.where(v > 0, np.minimum(1e-3 * (np.exp(v / 0.08) - 1), 3), -0.05)
    bd = v < -5
    i[bd] = -0.05 - (-5 - v[bd]) * 3.2
    ax.plot(v, i, color=C[0], lw=1.7)
    ax.axhline(0, color="#999", lw=0.6)
    ax.axvline(0, color="#999", lw=0.6)
    ax.set_xticks([])
    ax.set_yticks([])
    ax.set_ylim(-3.2, 3.2)
    ax.text(-0.3, 2.3, "順向導通\n(約 0.6 ~ 0.7 V 起)", fontsize=8, ha="right")
    ax.text(-4.6, 0.25, "逆向:只有微小漏電流", fontsize=8)
    ax.text(-5.9, -2.3, "崩潰\n$V_{BR}$", fontsize=8, color=C[1])
    ax.set_xlabel("V")
    ax.set_ylabel("I", rotation=0)
    ax.set_title("(b) 完整 I-V 曲線(示意,不同比例)", fontsize=9.5, loc="left")
    for sp in ("top", "right"):
        ax.spines[sp].set_visible(False)
    fig.subplots_adjust(wspace=0.3)
    save(fig, "d_iv")


def d_temp():
    fig, axs = plt.subplots(1, 2, figsize=(7.2, 2.6))
    ax = axs[0]
    I = np.logspace(-3, 0.5, 200)
    for i, (T, lab) in enumerate([(25, "25 °C"), (125, "125 °C")]):
        Vf = 0.62 + 0.05 * np.log10(I / 1e-3) * 1.2 - 0.002 * (T - 25) + 0.03 * I
        ax.semilogy(Vf, I, color=C[i], ls=LS[i], lw=1.6, label=lab)
    ax.set_xlabel("$V_F$ (V)")
    ax.set_ylabel("$I_F$ (A)")
    ax.legend(loc="upper left", frameon=False, fontsize=8)
    ax.set_title("(a) 溫度升高,V$_F$ 下降約 2 mV/°C", fontsize=9.5, loc="left")
    ax = axs[1]
    T = np.linspace(25, 150, 100)
    ax.semilogy(T, 0.05 * 2 ** ((T - 25) / 10), color=C[1], lw=1.6, ls="--", label="蕭特基")
    ax.semilogy(T, 0.0005 * 2 ** ((T - 25) / 10), color=C[0], lw=1.6, label="矽整流")
    ax.set_xlabel("接面溫度 (°C)")
    ax.set_ylabel("逆向漏電流 (mA)")
    ax.legend(loc="upper left", frameon=False, fontsize=8)
    ax.set_title("(b) 漏電流約每 10 °C 加倍(示意)", fontsize=9.5, loc="left")
    fig.subplots_adjust(wspace=0.32)
    save(fig, "d_temp")


def d_trr():
    fig, ax = plt.subplots(figsize=(6.4, 2.6))
    t = np.linspace(0, 10, 1000)
    i = np.ones_like(t) * 1.0
    fall = (t >= 2)
    i[fall] = 1.0 - (t[fall] - 2) * 0.9
    t0 = 2 + 1.0 / 0.9
    tp = 2 + 1.6 / 0.9
    rec = t >= tp
    i[rec] = -0.6 * np.exp(-(t[rec] - tp) / 0.6)
    ax.plot(t, i, color=C[0], lw=1.7, label="一般快速二極體")
    isch = np.where(t < 2, 1.0, np.maximum(1.0 - (t - 2) * 0.9, -0.05 * np.exp(-(t - t0) / 0.2)))
    ax.plot(t, isch, color=C[1], lw=1.4, ls="--", label="蕭特基(只有接面電容的小電流)")
    ax.axhline(0, color="#999", lw=0.6)
    ax.fill_between(t, 0, i, where=(t > t0) & (i < 0), color=C[2], alpha=0.25, lw=0)
    ax.annotate("", xy=(t0, -0.85), xytext=(tp + 1.4, -0.85), arrowprops=dict(arrowstyle="<->", lw=0.7))
    ax.text((t0 + tp + 1.4) / 2, -0.98, "$t_{rr}$", ha="center", va="top", fontsize=9)
    ax.annotate("$I_{RRM}$", xy=(tp, -0.6), xytext=(tp + 1.2, -0.45), fontsize=9,
                arrowprops=dict(arrowstyle="-", lw=0.6))
    ax.text(t0 + 0.2, -0.25, "$Q_{rr}$", fontsize=9, color="#444")
    ax.set_ylim(-1.2, 1.3)
    ax.set_xticks([])
    ax.set_yticks([0])
    ax.set_xlabel("時間")
    ax.set_ylabel("二極體電流")
    ax.legend(loc="upper right", frameon=False, fontsize=8)
    save(fig, "d_trr")


def d_circuits():
    """(a) 反接保護、(b) 齊納穩壓、(c) 二極體 OR。"""
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("+12 V 輸入", loc="left"))
        d.add(elm.Schottky().right().label("D1"))
        d.add(elm.Line().right().length(1.0))
        d.add(elm.Dot(open=True).label("至電路", loc="right"))
        d.add(elm.Dot(open=True).at((0, -2)).label("GND", loc="left"))
        d.add(elm.Line().right().length(3.0))
        d.add(elm.Dot(open=True))
    save_sd(d, "d_rev")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("$V_{in}$ 12 V", loc="left"))
        d.add(elm.ResistorIEC().right().label("R 330 Ω"))
        a = d.add(elm.Dot())
        d.add(elm.Zener().down().reverse().label("5.1 V", loc="bottom"))
        b = d.add(elm.Dot())
        d.add(elm.Line().right().at(a.center).length(1.6))
        c = d.add(elm.Dot())
        d.add(elm.ResistorIEC().down().label("負載\n10 mA", loc="bottom"))
        d.add(elm.Line().left().to(b.center))
        d.add(elm.Line().left().tox(0))
        d.add(elm.Dot(open=True))
        d.add(elm.Ground().at(b.center))
    save_sd(d, "d_zreg")
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("電源 A", loc="left"))
        d.add(elm.Schottky().right())
        a = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.0))
        d.add(elm.Dot(open=True).label("負載", loc="right"))
        d.add(elm.Dot(open=True).at((0, -1.6)).label("電源 B", loc="left"))
        d.add(elm.Schottky().right())
        d.add(elm.Line().up().to(a.center))
    save_sd(d, "d_or")


# ==================== 電晶體 ====================

def q_parts():
    parts.q_parts(save)


def q_symbols():
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        items = [(elm.BjtNpn(circle=True), "NPN", ("B", "C", "E")), (elm.BjtPnp(circle=True), "PNP", ("B", "C", "E")),
                 (elm.NMos(diode=True), "N 通道 MOSFET", ("G", "D", "S")), (elm.PMos(diode=True), "P 通道 MOSFET", ("G", "D", "S")),
                 (elm.IgbtN(circle=True), "IGBT", ("G", "C", "E"))]
        for i, (E, lab, pins) in enumerate(items):
            x = i * 3.2
            e = d.add(E.at((x, 0)).anchor("center"))
            if "base" in e.anchors:
                g, hi, lo = e.base, e.collector, e.emitter
            else:
                g = e.gate
                hi, lo = (e.drain, e.source) if e.drain[1] > e.source[1] else (e.source, e.drain)
            ph = pins[1] if not (lab.startswith("PNP") or lab.startswith("P 通道")) else (pins[2] if lab.startswith("PNP") else "S")
            pl = pins[2] if not (lab.startswith("PNP") or lab.startswith("P 通道")) else (pins[1] if lab.startswith("PNP") else "D")
            gx = 0.45 if lab == "IGBT" else 0.22
            d.add(elm.Label().at((g[0] - gx, g[1] + 0.22)).label(pins[0], fontsize=9))
            d.add(elm.Label().at((hi[0] + 0.25, hi[1])).label(ph, fontsize=9))
            d.add(elm.Label().at((lo[0] + 0.25, lo[1])).label(pl, fontsize=9))
            d.add(elm.Label().at((x, -1.75)).label(lab, fontsize=10))
    save_sd(d, "q_symbols")


def q_bjt():
    """NPN 結構與電流:射極 N+、基極 P(很薄)、集極 N。"""
    fig, ax = plt.subplots(figsize=(6.2, 2.3))
    ax.set_xlim(-0.6, 7.4)
    ax.set_ylim(-1.15, 1.7)
    ax.axis("off")
    ax.add_patch(Rectangle((0, 0), 2.4, 1, fc="#d5dfee", ec=C[0], lw=0.8))
    ax.add_patch(Rectangle((2.4, 0), 0.7, 1, fc="#f1d7c9", ec=C[0], lw=0.8))
    ax.add_patch(Rectangle((3.1, 0), 3.0, 1, fc="#e4ebf5", ec=C[0], lw=0.8))
    ax.text(1.2, 0.5, "射極 E\nN+", ha="center", va="center", fontsize=9)
    ax.text(2.75, 0.5, "基極\nB\nP", ha="center", va="center", fontsize=8, linespacing=1.1)
    ax.text(4.6, 0.5, "集極 C\nN", ha="center", va="center", fontsize=9)
    for y in (0.22, 0.5, 0.78):
        ax.annotate("", xy=(5.6, y), xytext=(0.55, y), arrowprops=dict(arrowstyle="->", color="#2c5aa0", lw=0.9))
    ax.annotate("", xy=(2.75, 1.0), xytext=(2.75, 1.55), arrowprops=dict(arrowstyle="->", color=C[1], lw=1.2))
    ax.text(2.9, 1.35, "$I_B$(小)", fontsize=9, color=C[1])
    ax.text(3.15, -0.3, "電子從射極注入,大部分穿過很薄的基極被集極收走", fontsize=8, color="#2c5aa0")
    ax.annotate("", xy=(7.2, 0.5), xytext=(6.1, 0.5), arrowprops=dict(arrowstyle="<-", color=C[0], lw=1.2))
    ax.text(6.25, 0.72, "$I_C$", fontsize=9)
    ax.annotate("", xy=(-0.55, 0.5), xytext=(0, 0.5), arrowprops=dict(arrowstyle="->", color=C[0], lw=1.2))
    ax.text(-0.5, 0.72, "$I_E$", fontsize=9)
    ax.text(0, -0.75, "(箭號為電子流方向;傳統電流方向相反:$I_C$ 流進集極、$I_E$ 流出射極)", fontsize=7.5, color="#555")
    save(fig, "q_bjt")


def q_bjt_iv():
    fig, ax = plt.subplots(figsize=(5.4, 2.9))
    V = np.linspace(0, 10, 400)
    for k, ib in enumerate([20, 40, 60, 80, 100]):
        ic = ib * 0.15 * (1 - np.exp(-V / 0.18)) * (1 + V / 60)
        ax.plot(V, ic, color=C[0], lw=1.3)
        ax.text(10.1, ic[-1], f"$I_B$ = {ib} µA", fontsize=7.5, va="center")
    ax.fill_between([0, 0.35], 0, 21, color=C[1], alpha=0.12, lw=0)
    ax.text(0.45, 20.6, "← 飽和區(開關的 ON)", fontsize=8, color=C[1], va="top")
    ax.fill_between([0, 10], 0, 0.5, color=C[2], alpha=0.18, lw=0)
    ax.text(6.0, 0.9, "截止區 ($I_B$ = 0,開關的 OFF)", fontsize=8, color="#444")
    ax.text(4.0, 11.2, "主動區:$I_C ≈ β · I_B$(放大)", fontsize=8.5)
    ax.set_xlim(0, 12.2)
    ax.set_ylim(0, 21)
    ax.set_xlabel("$V_{CE}$ (V)")
    ax.set_ylabel("$I_C$ (mA)")
    ax.set_xticks([0, 2, 4, 6, 8, 10])
    save(fig, "q_bjt_iv")


def q_mos():
    """N 通道增強型 MOSFET 剖面(教科書的平面結構)。"""
    fig, axs = plt.subplots(1, 2, figsize=(7.2, 2.3))
    for ax, on in zip(axs, (False, True)):
        ax.set_xlim(-0.3, 6.3)
        ax.set_ylim(-1.0, 2.3)
        ax.axis("off")
        ax.add_patch(Rectangle((0, -0.6), 6, 1.6, fc="#f1d7c9", ec=C[0], lw=0.8))
        ax.add_patch(Rectangle((0.4, 0.45), 1.4, 0.55, fc="#d5dfee", ec=C[0], lw=0.7))
        ax.add_patch(Rectangle((4.2, 0.45), 1.4, 0.55, fc="#d5dfee", ec=C[0], lw=0.7))
        ax.add_patch(Rectangle((1.6, 1.0), 2.8, 0.16, fc="#eeeeee", ec=C[0], lw=0.6))
        ax.add_patch(Rectangle((1.6, 1.16), 2.8, 0.32, fc="#888", ec=C[0], lw=0.7))
        ax.text(1.1, 0.72, "N+", ha="center", va="center", fontsize=8.5)
        ax.text(4.9, 0.72, "N+", ha="center", va="center", fontsize=8.5)
        ax.text(3.0, -0.25, "P 型基體", ha="center", fontsize=8.5)
        for x, lab in ((1.1, "S"), (3.0, "G"), (4.9, "D")):
            y0 = 1.48 if lab == "G" else 1.0
            ax.plot([x, x], [y0, 1.95], color=C[0], lw=1.2)
            ax.text(x, 2.0, lab, ha="center", va="bottom", fontsize=9)
        ax.annotate("氧化層", xy=(4.3, 1.08), xytext=(5.0, 1.6), fontsize=7.5, arrowprops=dict(arrowstyle="-", lw=0.5))
        if on:
            ax.add_patch(Rectangle((1.8, 0.86), 2.4, 0.13, fc="#2c5aa0", ec="none", alpha=0.8))
            ax.text(3.0, 0.45, "N 型通道", ha="center", fontsize=8, color="#2c5aa0")
            ax.set_title("(b) $V_{GS}$ > $V_{GS(th)}$:閘極下方感應出電子通道,D-S 導通", fontsize=8.5, loc="left")
        else:
            ax.set_title("(a) $V_{GS}$ = 0:D-S 之間是兩個背對背的 PN 接面,不導通", fontsize=8.5, loc="left")
    fig.subplots_adjust(wspace=0.08)
    save(fig, "q_mos")


def q_mos_iv():
    fig, axs = plt.subplots(1, 2, figsize=(7.2, 2.8))
    ax = axs[0]
    vgs = np.linspace(0, 6, 300)
    for i, (T, vth, k) in enumerate([(25, 2.6, 9.0), (125, 2.1, 5.2)]):
        idd = np.where(vgs > vth, k * (vgs - vth) ** 2, 0)
        ax.plot(vgs, idd, color=C[i], ls=LS[i], lw=1.6)
    ax.text(4.55, 50, "25 °C", fontsize=8, ha="right")
    ax.text(5.15, 30, "125 °C", fontsize=8, color=C[1])
    ax.axvline(2.6, color="#999", lw=0.6, ls=":")
    ax.text(2.65, 62, "$V_{GS(th)}$", fontsize=8)
    ax.set_xlim(0, 6)
    ax.set_ylim(0, 70)
    ax.set_xlabel("$V_{GS}$ (V)")
    ax.set_ylabel("$I_D$ (A)")
    ax.set_title("(a) 轉移特性(示意)", fontsize=9.5, loc="left")
    ax = axs[1]
    vds = np.linspace(0, 6, 400)
    for vg, isat in [(4.0, 18), (4.5, 33), (5.0, 50), (10.0, 200)]:
        r = 0.006 + 0.08 / (vg - 2.5) ** 2
        idd = isat * np.tanh(vds / (r * isat))
        ax.plot(vds, idd, color=C[0], lw=1.3)
        if vg < 10:
            ax.text(6.1, idd[-1], f"$V_{{GS}}$ = {vg:g} V", fontsize=7.5, va="center")
    ax.text(0.75, 65, "$V_{GS}$ = 10 V", fontsize=7.5)
    ax.annotate("線性區(像電阻 $R_{DS(on)}$)", xy=(0.38, 47), xytext=(2.3, 57), fontsize=7.5, color=C[1],
                arrowprops=dict(arrowstyle="-", lw=0.6, color=C[1]))
    ax.text(3.0, 25, "飽和區(恆流)", fontsize=7.5, color="#444")
    ax.set_xlim(0, 8)
    ax.set_ylim(0, 70)
    ax.set_xticks([0, 2, 4, 6])
    ax.set_xlabel("$V_{DS}$ (V)")
    ax.set_ylabel("$I_D$ (A)")
    ax.set_title("(b) 輸出特性(示意)", fontsize=9.5, loc="left")
    fig.subplots_adjust(wspace=0.3)
    save(fig, "q_mos_iv")


def q_gate():
    fig, ax = plt.subplots(figsize=(5.0, 2.7))
    q = [0, 8, 22, 40]
    v = [0, 4.2, 4.2, 10]
    ax.plot(q, v, color=C[0], lw=1.8)
    ax.axhline(4.2, color="#999", lw=0.5, ls=":")
    ax.text(15, 4.55, "米勒平台", ha="center", fontsize=8.5, color=C[1])
    for x0, x1, lab, y in ((0, 8, "$Q_{GS}$", 6.0), (8, 22, "$Q_{GD}$", 6.0), (0, 40, "$Q_G$", 11.2)):
        ax.annotate("", xy=(x0, y), xytext=(x1, y), arrowprops=dict(arrowstyle="<->", lw=0.6))
        ax.text((x0 + x1) / 2, y + 0.25, lab, ha="center", fontsize=8.5)
        for xx in (x0, x1):
            ax.plot([xx, xx], [0, y], color="#bbb", lw=0.4, ls=":")
    ax.text(24, 1.0, "平台期間 $V_{DS}$ 從高壓掉到接近 0,\n驅動電流都拿去對 $C_{GD}$ 放電", fontsize=7.5, color="#444")
    ax.set_xlim(0, 42)
    ax.set_ylim(0, 12.5)
    ax.set_yticks([0, 2, 4, 6, 8, 10])
    ax.set_xlabel("閘極電荷 $Q_G$ (nC)")
    ax.set_ylabel("$V_{GS}$ (V)")
    save(fig, "q_gate")


def q_swloss():
    fig, axs = plt.subplots(2, 1, figsize=(6.0, 3.0), sharex=True, gridspec_kw=dict(height_ratios=[1.6, 1]))
    t = np.linspace(0, 10, 1000)

    def ramp(t, a, b):
        return np.clip((t - a) / (b - a), 0, 1)
    i = ramp(t, 1.5, 2.3) - ramp(t, 7.0, 7.8)
    v = 1 - ramp(t, 2.3, 3.3) + ramp(t, 6.2, 7.0)
    v = 0.04 + 0.96 * v
    ax = axs[0]
    ax.plot(t, v, color=C[0], lw=1.6, label="$V_{DS}$")
    ax.plot(t, i, color=C[1], lw=1.6, ls="--", label="$I_D$")
    ax.set_yticks([])
    ax.set_ylim(-0.05, 1.3)
    ax.legend(loc="center right", frameon=False, fontsize=8)
    ax.text(2.4, 1.07, "導通", ha="center", fontsize=8)
    ax.text(7.0, 1.07, "關斷", ha="center", fontsize=8)
    ax.text(4.7, 0.18, "導通損耗 $I^2 R_{DS(on)}$", ha="center", fontsize=8, color="#444")
    ax = axs[1]
    p = v * i
    ax.fill_between(t, 0, p, color=C[1], alpha=0.35, lw=0)
    ax.plot(t, p, color=C[1], lw=1.2)
    ax.set_yticks([])
    ax.set_ylabel("$v · i$", fontsize=9)
    ax.text(0.2, 0.6, "切換損耗 →", fontsize=8, color=C[1])
    ax.text(9.9, 0.6, "← 切換損耗", ha="right", fontsize=8, color=C[1])
    ax.set_ylim(0, 1.15)
    ax.set_xticks([])
    ax.set_xlabel("時間")
    fig.subplots_adjust(hspace=0.12)
    save(fig, "q_swloss")


def q_rdson():
    fig, ax = plt.subplots(figsize=(4.4, 2.5))
    T = np.linspace(-50, 150, 200)
    for i, (lab, a) in enumerate([("低壓 MOSFET(30 ~ 60 V)", 0.0045), ("高壓 MOSFET(600 V 等級)", 0.0075)]):
        ax.plot(T, (1 + a * (T - 25) + 1.2e-5 * (T - 25) ** 2), color=C[i], ls=LS[i], lw=1.6, label=lab)
    ax.axhline(1, color="#999", lw=0.5)
    ax.set_xlabel("接面溫度 $T_J$ (°C)")
    ax.set_ylabel("$R_{DS(on)}$ / $R_{DS(on)}$(25 °C)")
    ax.legend(loc="upper left", frameon=False, fontsize=7.5)
    ax.set_ylim(0.5, 2.4)
    save(fig, "q_rdson")


def q_soa():
    fig, ax = plt.subplots(figsize=(5.0, 3.0))
    V = np.logspace(-1, 2, 200)
    vmax = 60
    lim_r = V / 0.012
    for i, (lab, pw) in enumerate([("10 µs", 3000), ("100 µs", 700), ("1 ms", 180), ("DC", 45)]):
        I = np.minimum(np.minimum(lim_r, 120), pw / V)
        # 熱點效應:脈寬長時,高壓段額外下彎
        if lab in ("1 ms", "DC"):
            I = np.where(V > 15, I * (15 / V) ** 0.6, I)
        m = V <= vmax
        ax.loglog(V[m], I[m], color=C[0] if lab != "DC" else C[1], ls="-" if lab != "DC" else "--", lw=1.3)
        k = np.searchsorted(V, 20)
        ax.text(V[k] * 1.05, I[k] * 1.15, lab, fontsize=7.5, color=C[0] if lab != "DC" else C[1])
    ax.axvline(vmax, color=C[0], lw=1.3)
    ax.text(vmax * 0.95, 0.15, "$V_{DS(max)}$", fontsize=8, ha="right")
    ax.text(0.13, 0.5, "$R_{DS(on)}$ 限制", fontsize=7.5, rotation=33)
    ax.text(0.2, 135, "電流上限(封裝/焊線)", fontsize=7.5)
    ax.text(1.0, 0.25, "等功率線:$V · I$ = 定值\n(脈寬越長,能承受的功率越低)", fontsize=7.5, color="#444")
    ax.set_xlim(0.1, 100)
    ax.set_ylim(0.1, 400)
    ax.set_xlabel("$V_{DS}$ (V)")
    ax.set_ylabel("$I_D$ (A)")
    ax.grid(True, which="both", alpha=0.25)
    save(fig, "q_soa")


def q_circuits():
    # (a) NPN 驅動繼電器
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        q = d.add(elm.BjtNpn(circle=True).anchor("base").at((0, 0)))
        d.add(elm.Line().left().at(q.base).length(0.8))
        p = d.add(elm.Dot())
        d.add(elm.ResistorIEC().left().label("$R_B$ 820 Ω"))
        d.add(elm.Dot(open=True).label("GPIO\n3.3 V", loc="left"))
        d.add(elm.ResistorIEC().down().at(p.center).label("10 kΩ", loc="bottom"))
        d.add(elm.Ground())
        d.add(elm.Ground().at(q.emitter))
        d.add(elm.Line().up().at(q.collector).length(0.5))
        a = d.add(elm.Dot())
        d.add(elm.Inductor2(loops=3).up().label("繼電器線圈\n12 V / 400 Ω", loc="top", ofst=0.5))
        b = d.add(elm.Dot())
        d.add(elm.Line().up().length(0.4))
        d.add(elm.Dot(open=True).label("+12 V", loc="right"))
        d.add(elm.Line().right().at(a.center).length(1.2))
        d.add(elm.Diode().up().label("1N4148", loc="bottom"))
        d.add(elm.Line().left().to(b.center))
    save_sd(d, "q_relay")
    # (b) N-MOS 低側開關
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        m = d.add(elm.NMos(diode=True).anchor("gate").at((0, 0)))
        d.add(elm.ResistorIEC().left().at(m.gate).label("$R_G$ 10 Ω"))
        g = d.add(elm.Dot())
        d.add(elm.Line().left().length(0.8))
        d.add(elm.Dot(open=True).label("PWM\n(驅動 IC)", loc="left"))
        d.add(elm.ResistorIEC().down().at(g.center).label("$R_{GS}$\n47 kΩ", loc="bottom"))
        d.add(elm.Ground())
        top, bot = (m.drain, m.source) if m.drain[1] > m.source[1] else (m.source, m.drain)
        d.add(elm.Ground().at(bot))
        d.add(elm.Line().up().at(top).length(0.4))
        a = d.add(elm.Dot())
        d.add(elm.Inductor2(loops=3).up().label("負載\n(電磁閥、馬達)", loc="top", ofst=0.5))
        b = d.add(elm.Dot())
        d.add(elm.Line().up().length(0.4))
        d.add(elm.Dot(open=True).label("+24 V", loc="right"))
        d.add(elm.Line().right().at(a.center).length(1.2))
        d.add(elm.Schottky().up())
        d.add(elm.Line().left().to(b.center))
    save_sd(d, "q_low")
    # (c) P-MOS 反接保護:D 接輸入、S 接負載,G 經電阻接地,齊納限制 V_GS
    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0)
        d.add(elm.Dot(open=True).label("$V_{in}$ +", loc="left"))
        d.add(elm.Line().right().length(0.8))
        m = d.add(elm.PMos(diode=True).theta(90).flip().anchor("drain"))
        d.add(elm.Line().right().at(m.source).length(1.0))
        o = d.add(elm.Dot())
        d.add(elm.Line().right().length(1.4))
        d.add(elm.Dot(open=True).label("至電路", loc="right"))
        d.add(elm.Zener().down().reverse().at(o.center).toy(m.gate[1] - 0.9).label("12 V", loc="bottom"))
        z = d.add(elm.Dot())
        d.add(elm.Line().left().tox(m.gate[0]))
        d.add(elm.Line().up().to(m.gate))
        d.add(elm.ResistorIEC().down().at(z.center).label("100 kΩ", loc="bottom"))
        gnd = d.add(elm.Dot())
        d.add(elm.Line().left().tox(0))
        d.add(elm.Dot(open=True).label("GND", loc="left"))
        d.add(elm.Line().right().at(gnd.center).length(2.2))
        d.add(elm.Dot(open=True))
        d.add(elm.Label().at((m.center[0], m.center[1] + 0.9)).label("P-MOS", fontsize=9))
    save_sd(d, "q_revp")


def f_parts():
    parts.f_parts(save)


def r_parts():
    parts.r_parts(save)


def c_parts():
    parts.c_parts(save)


ALL = [r_symbols, r_parts, r_colorcode, r_divider_led, r_temp, r_derating,
       c_symbols, c_parts, c_rc_curve, c_model, c_impedance, c_temp, c_dcbias,
       c_circuits, c_lpf, c_ripple,
       l_symbols, l_parts, l_model, l_impedance, l_rl_curve, l_sat, l_bead,
       l_circuits, l_buck_wave, l_lc_lpf,
       s_symbols, s_parts, s_waves, s_vi, s_response, s_ppp, s_circuits,
       f_symbols, f_parts, f_tcc, f_arc, f_pptc, f_circuits,
       x_parts, x_position, x_noise, x_impedance, x_selfheal, x_discharge, x_filter,
       o_parts, o_symbols, o_structure, o_ctr, o_aging, o_speed, o_circuits,
       t_parts, t_symbols, t_model, t_bh, t_winding, t_flyback_wave, t_rect, t_circuits,
       d_parts, d_symbols, d_pn, d_iv, d_temp, d_trr, d_circuits,
       q_parts, q_symbols, q_bjt, q_bjt_iv, q_mos, q_mos_iv, q_gate, q_swloss, q_rdson, q_soa, q_circuits]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for fn in ALL:
        fn()
        print("  fig:", fn.__name__)


if __name__ == "__main__":
    main()
