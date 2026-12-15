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
from matplotlib.patches import FancyBboxPatch, Rectangle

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

# 深色系配色 + 不同線型,印成黑白仍可區分
C = ["#1f4e79", "#c0504d", "#4f7f3a", "#8064a2", "#d08a1a"]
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
    a1.set_title("固定電阻:TCR 造成的阻值變化")
    a1.set_xlabel("溫度 (°C)")
    a1.set_ylabel("ΔR / R₂₅ (%)")
    a1.legend(loc="upper left", frameon=False)

    Tk = T + 273.15
    r_ntc = 10e3 * np.exp(3950 * (1 / Tk - 1 / 298.15))  # 10 kΩ, B=3950
    a2.semilogy(T, r_ntc, color=C[0], label="NTC 10 kΩ, B=3950")
    # PTC(陶瓷型):居禮點約 120 °C 後阻值暴增,示意
    r_ptc = 100 * (1 + 0.002 * (T - 25)) * (1 + 1e4 / (1 + np.exp(-(T - 125) / 4)))
    a2.semilogy(T, r_ptc, color=C[1], ls="--", label="PTC 100 Ω(示意)")
    a2.set_title("熱敏電阻:阻值 vs 溫度")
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
    ax.set_title("典型晶片電阻的功率降額曲線")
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
    ax.set_title("RC 充放電曲線")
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
    ax.set_title("實際電容的阻抗頻率特性")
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
    ax.set_title("MLCC 介質溫度特性(示意)")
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
    ax.set_title("MLCC DC 偏壓特性(示意):體積越小、容值掉越多")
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
    ax.set_title("RC 低通濾波器頻率響應")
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
    ax.set_title("全波整流濾波:電容在峰值間供電給負載")
    ax.legend(loc="lower right", frameon=False)
    save(fig, "c_ripple")


ALL = [r_symbols, r_colorcode, r_divider_led, r_temp, r_derating,
       c_symbols, c_rc_curve, c_model, c_impedance, c_temp, c_dcbias,
       c_circuits, c_lpf, c_ripple]


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for fn in ALL:
        fn()
        print("  fig:", fn.__name__)


if __name__ == "__main__":
    main()
