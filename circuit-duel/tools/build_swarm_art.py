"""產生「元件風暴」模式的佔位美術（賽璐璐風：粗黑外框＋平塗＋一階陰影）。

    python3 tools/build_swarm_art.py [--preview out.png]

輸出 assets/swarm/atlas.png、assets/swarm/floor.png 與 scripts/swarm/swarm_frames.gd。
之後換成正式手繪素材時，只要圖集裡的名稱與腳底位置一致，遊戲程式不用改。
"""
import math, pathlib, random, sys
from PIL import Image, ImageDraw, ImageFilter

ROOT = pathlib.Path(__file__).resolve().parent.parent
SS = 4                      # 超取樣倍率
INK = (16, 20, 33, 255)
random.seed(7)


class Cell:
    """一格畫布：以最終像素為單位下指令，內部放大 SS 倍畫，最後縮回來。"""
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def _p(self, pts):
        return [(x * SS, y * SS) for x, y in pts]

    def poly(self, pts, fill, ow=2.5):
        self.d.polygon(self._p(pts), fill=fill)
        if ow:
            self.d.line(self._p(pts + [pts[0], pts[1]]), fill=INK, width=int(ow * SS), joint="curve")

    def rrect(self, x0, y0, x1, y1, r, fill, ow=2.5):
        self.d.rounded_rectangle([x0 * SS, y0 * SS, x1 * SS, y1 * SS], r * SS, fill=fill, outline=INK if ow else None, width=int(ow * SS))

    def ell(self, cx, cy, rx, ry, fill, ow=2.5):
        self.d.ellipse([(cx - rx) * SS, (cy - ry) * SS, (cx + rx) * SS, (cy + ry) * SS], fill=fill, outline=INK if ow else None, width=int(ow * SS))

    def line(self, pts, col, w):
        self.d.line(self._p(pts), fill=col, width=int(w * SS), joint="curve")
        for x, y in (pts[0], pts[-1]):
            r = w / 2
            self.d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=col)

    def leg(self, pts, col=(70, 74, 92, 255), w=3.5):
        self.line(pts, INK, w + 3.5)
        self.line(pts, col, w)

    def glow(self, cx, cy, r, col, alpha=150):
        g = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        ImageDraw.Draw(g).ellipse([(cx - r) * SS, (cy - r) * SS, (cx + r) * SS, (cy + r) * SS], fill=col[:3] + (alpha,))
        g = g.filter(ImageFilter.GaussianBlur(r * SS * 0.45))
        self.im = Image.alpha_composite(g, self.im) if False else Image.alpha_composite(self.im, g)
        self.d = ImageDraw.Draw(self.im)

    def eye(self, cx, cy, r, iris=(255, 240, 160, 255), look=(-0.25, 0.1)):
        self.ell(cx, cy, r, r, (255, 255, 255, 255), 2.2)
        self.ell(cx + look[0] * r, cy + look[1] * r, r * 0.55, r * 0.55, iris, 0)
        self.ell(cx + look[0] * r, cy + look[1] * r, r * 0.3, r * 0.3, INK, 0)
        self.ell(cx + look[0] * r - r * 0.25, cy + look[1] * r - r * 0.3, r * 0.16, r * 0.16, (255, 255, 255, 255), 0)

    def out(self):
        return self.im.resize((self.w, self.h), Image.LANCZOS)


def legs4(c, cx, base_y, spread, foot_y, phase):
    """四隻腳；phase 0/1 交替抬腳。"""
    for k, sx in enumerate((-1.0, -0.45, 0.45, 1.0)):
        lift = 5 if (k + phase) % 2 == 0 else 0
        x0 = cx + sx * spread * 0.55
        x1 = cx + sx * spread * 1.05
        c.leg([(x0, base_y), (x1, base_y - 9 - lift), (x1 + sx * 5, foot_y - lift)])


def led(phase):
    c = Cell(96, 96)
    c.glow(48, 50, 26, (255, 60, 50), 90)
    legs4(c, 48, 66, 26, 90, phase)
    c.rrect(31, 60, 65, 72, 4, (120, 124, 140, 255))                 # 金屬底座
    c.d.pieslice([30 * SS, 22 * SS, 66 * SS, 58 * SS], 180, 360, fill=(230, 52, 52, 255))
    c.d.rectangle([30 * SS, 40 * SS, 66 * SS, 62 * SS], fill=(230, 52, 52, 255))
    c.d.rectangle([52 * SS, 40 * SS, 66 * SS, 62 * SS], fill=(168, 30, 44, 255))   # 一階陰影
    c.d.arc([30 * SS, 22 * SS, 66 * SS, 58 * SS], 180, 360, fill=INK, width=int(2.5 * SS))
    c.line([(30, 40), (30, 62)], INK, 2.5)
    c.line([(66, 40), (66, 62)], INK, 2.5)
    c.line([(30, 62), (66, 62)], INK, 2.5)
    c.line([(36, 34), (38, 28)], (255, 170, 160, 255), 3)             # 高光
    c.eye(46, 47, 9.5, (255, 220, 90, 255))
    return c.out()


def resistor(phase):
    c = Cell(96, 96)
    legs4(c, 48, 64, 28, 90, phase)
    c.rrect(18, 40, 78, 68, 13, (232, 178, 110, 255))
    c.d.rounded_rectangle([18 * SS, 56 * SS, 78 * SS, 68 * SS], 10 * SS, fill=(196, 132, 74, 255))
    for x, col in ((40, (200, 60, 40, 255)), (50, (60, 60, 70, 255)), (60, (230, 150, 40, 255)), (69, (220, 200, 90, 255))):
        c.d.rectangle([x * SS, 41 * SS, (x + 5) * SS, 67 * SS], fill=col)
    c.d.rounded_rectangle([18 * SS, 40 * SS, 78 * SS, 68 * SS], 13 * SS, outline=INK, width=int(2.5 * SS))
    c.line([(8, 54), (18, 54)], INK, 5)
    c.line([(78, 54), (88, 54)], INK, 5)
    c.line([(8, 54), (18, 54)], (170, 174, 190, 255), 2.5)
    c.line([(78, 54), (88, 54)], (170, 174, 190, 255), 2.5)
    c.eye(29, 53, 8.5, (255, 120, 60, 255))
    return c.out()


def capacitor(phase):
    c = Cell(96, 96)
    legs4(c, 48, 72, 24, 91, phase)
    c.rrect(28, 22, 68, 78, 9, (52, 104, 214, 255))
    c.d.rounded_rectangle([54 * SS, 24 * SS, 66 * SS, 76 * SS], 6 * SS, fill=(34, 68, 160, 255))
    c.d.rectangle([29.5 * SS, 62 * SS, 66.5 * SS, 68 * SS], fill=(214, 222, 240, 255))      # 標示帶
    c.ell(48, 24, 20, 7, (196, 204, 222, 255))
    c.line([(40, 24), (56, 24)], (120, 128, 150, 255), 2)
    c.line([(48, 20), (48, 28)], (120, 128, 150, 255), 2)
    c.line([(33, 34), (33, 54)], (150, 190, 255, 255), 3)
    c.eye(45, 46, 10, (120, 230, 255, 255))
    return c.out()


def brute(phase):
    c = Cell(192, 192)
    c.glow(96, 100, 60, (190, 70, 255), 70)
    lift = 6 if phase else 0
    c.rrect(52, 140 - lift, 84, 184 - lift, 6, (88, 64, 150, 255))
    c.rrect(108, 140 - (6 - lift), 140, 184 - (6 - lift), 6, (88, 64, 150, 255))
    for sx in (-1, 1):                                                 # 手臂與爪
        ax = 96 + sx * 66
        c.rrect(ax - 14, 78, ax + 14, 138, 8, (104, 76, 172, 255))
        for k in (-1, 0, 1):
            c.poly([(ax + k * 9 - 4, 136), (ax + k * 9 + 4, 136), (ax + k * 9, 156)], (200, 204, 220, 255), 2)
    c.rrect(42, 56, 150, 148, 14, (126, 92, 204, 255))
    c.d.rounded_rectangle([110 * SS, 60 * SS, 147 * SS, 145 * SS], 10 * SS, fill=(92, 64, 160, 255))
    for k in range(4):                                                 # 頂部線圈
        x = 62 + k * 22
        c.rrect(x - 7, 34, x + 7, 58, 4, (214, 150, 70, 255), 2)
        for y in (40, 46, 52):
            c.line([(x - 6, y), (x + 6, y)], (150, 96, 40, 255), 1.5)
    for k in range(5):                                                 # 散熱鰭
        c.line([(52 + k * 6, 124), (52 + k * 6, 140)], (70, 48, 128, 255), 2.5)
    c.eye(92, 96, 22, (255, 90, 200, 255), (-0.2, 0.05))
    c.line([(60, 66), (82, 62)], (190, 160, 250, 255), 4)
    return c.out()


def gem():
    c = Cell(40, 40)
    c.glow(20, 20, 14, (80, 255, 150), 120)
    pts = [(20 + 12 * math.cos(math.radians(a)), 20 + 12 * math.sin(math.radians(a))) for a in range(30, 390, 60)]
    c.poly(pts, (70, 226, 130, 255), 2)
    c.poly([(20, 9.5), (29, 14.5), (20, 20), (11, 14.5)], (170, 255, 200, 255), 0)
    return c.out()


def bomb():
    c = Cell(48, 48)
    c.rrect(13, 12, 35, 42, 6, (240, 150, 50, 255))
    c.d.rounded_rectangle([26 * SS, 14 * SS, 33 * SS, 40 * SS], 4 * SS, fill=(196, 104, 30, 255))
    c.ell(24, 13, 11, 4, (210, 214, 228, 255), 2)
    c.line([(24, 9), (27, 3)], INK, 4)
    c.line([(24, 9), (27, 3)], (255, 240, 140, 255), 2)
    c.d.rectangle([14.5 * SS, 30 * SS, 33.5 * SS, 34 * SS], fill=(255, 236, 170, 255))
    return c.out()


def coil():
    c = Cell(64, 64)
    c.glow(32, 20, 18, (120, 220, 255), 140)
    c.rrect(22, 48, 42, 58, 3, (90, 96, 118, 255))
    c.rrect(26, 26, 38, 50, 3, (214, 150, 70, 255), 2)
    for y in (31, 36, 41, 46):
        c.line([(26, y), (38, y)], (150, 96, 40, 255), 1.5)
    c.ell(32, 20, 12, 8, (190, 240, 255, 255))
    c.ell(29, 18, 4, 2.5, (255, 255, 255, 255), 0)
    return c.out()


def shadow():
    c = Cell(96, 40)
    g = Image.new("RGBA", c.im.size, (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse([14 * SS, 8 * SS, 82 * SS, 32 * SS], fill=(0, 0, 0, 120))
    return g.filter(ImageFilter.GaussianBlur(3 * SS)).resize((96, 40), Image.LANCZOS)


def glow_dot():
    c = Cell(64, 64)
    g = Image.new("RGBA", c.im.size, (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse([14 * SS, 14 * SS, 50 * SS, 50 * SS], fill=(255, 255, 255, 255))
    return g.filter(ImageFilter.GaussianBlur(7 * SS)).resize((64, 64), Image.LANCZOS)


def icon(kind):
    c = Cell(64, 64)
    if kind == "blade":
        c.poly([(14, 50), (20, 56), (50, 16), (52, 10), (46, 12)], (120, 235, 255, 255), 2.5)
        c.line([(12, 44), (26, 58)], INK, 7)
        c.line([(12, 44), (26, 58)], (230, 234, 245, 255), 3.5)
    elif kind == "tesla":
        c.im.alpha_composite(coil().resize((64 * SS, 64 * SS), Image.LANCZOS))
        c.d = ImageDraw.Draw(c.im)
        c.line([(46, 10), (52, 18), (47, 20), (56, 30)], (255, 240, 140, 255), 2.5)
    elif kind == "bomb":
        c.im.alpha_composite(bomb().resize((60 * SS, 60 * SS), Image.LANCZOS), (2 * SS, 2 * SS))
        c.d = ImageDraw.Draw(c.im)
    elif kind == "laser":
        c.glow(22, 42, 14, (255, 60, 60), 150)
        c.line([(22, 42), (56, 8)], (255, 90, 90, 255), 5)
        c.line([(22, 42), (56, 8)], (255, 230, 230, 255), 2)
        c.ell(22, 42, 9, 9, (255, 70, 70, 255))
        c.ell(20, 40, 3, 3, (255, 220, 220, 255), 0)
    elif kind == "speed":
        for k, a in enumerate((255, 190, 120)):
            x = 40 - k * 14
            c.poly([(x, 16), (x + 16, 32), (x, 48), (x - 5, 43), (x + 6, 32), (x - 5, 21)], (90, 230, 200, a), 2 if k == 0 else 0)
    elif kind == "hp":
        c.ell(23, 26, 12, 12, (240, 80, 100, 255), 0)
        c.ell(41, 26, 12, 12, (240, 80, 100, 255), 0)
        c.poly([(11.5, 31), (52.5, 31), (32, 54)], (240, 80, 100, 255), 0)
        c.line([(32, 24), (32, 42)], (255, 255, 255, 255), 5)
        c.line([(23, 33), (41, 33)], (255, 255, 255, 255), 5)
    elif kind == "magnet":
        c.d.arc([14 * SS, 12 * SS, 50 * SS, 48 * SS], 180, 360, fill=INK, width=int(14 * SS))
        c.d.arc([16 * SS, 14 * SS, 48 * SS, 46 * SS], 180, 360, fill=(230, 60, 70, 255), width=int(10 * SS))
        for x in (14, 40):
            c.rrect(x, 30, x + 10, 52, 1, (230, 60, 70, 255), 2)
            c.rrect(x, 42, x + 10, 52, 1, (220, 224, 236, 255), 2)
    elif kind == "haste":
        c.ell(32, 34, 20, 20, (250, 250, 255, 255))
        c.line([(32, 34), (32, 21)], INK, 3.5)
        c.line([(32, 34), (42, 38)], INK, 3.5)
        c.rrect(27, 6, 37, 14, 2, (255, 210, 63, 255), 2)
    elif kind == "power":
        c.poly([(32, 8), (52, 30), (40, 30), (40, 54), (24, 54), (24, 30), (12, 30)], (255, 210, 63, 255), 2.5)
    elif kind == "repair":
        c.ell(32, 32, 22, 22, (90, 214, 140, 255))
        c.line([(32, 20), (32, 44)], (255, 255, 255, 255), 7)
        c.line([(20, 32), (44, 32)], (255, 255, 255, 255), 7)
    elif kind == "skull":
        c.rrect(12, 12, 52, 46, 12, (232, 236, 246, 255))
        c.rrect(22, 40, 42, 56, 3, (232, 236, 246, 255))
        c.ell(24, 30, 6, 7, INK, 0)
        c.ell(40, 30, 6, 7, INK, 0)
        for x in (28, 32, 36):
            c.line([(x, 46), (x, 55)], INK, 1.5)
    return c.out()


def chip():
    c = Cell(256, 200)
    g = Image.new("RGBA", c.im.size, (0, 0, 0, 0))
    ImageDraw.Draw(g).rounded_rectangle([30 * SS, 60 * SS, 244 * SS, 192 * SS], 10 * SS, fill=(0, 0, 0, 110))
    c.im = Image.alpha_composite(c.im, g.filter(ImageFilter.GaussianBlur(6 * SS)))
    c.d = ImageDraw.Draw(c.im)
    for k in range(9):                                        # 接腳（上、下）
        x = 44 + k * 20
        c.rrect(x, 22, x + 9, 44, 2, (200, 204, 218, 255), 2)
        c.rrect(x, 150, x + 9, 180, 2, (170, 174, 190, 255), 2)
    c.rrect(26, 36, 230, 166, 8, (30, 32, 44, 255), 3)        # 側面
    c.rrect(26, 36, 230, 146, 8, (48, 51, 66, 255), 3)        # 頂面
    c.ell(46, 56, 6, 6, (30, 32, 44, 255), 0)
    for y in (82, 96, 110):
        c.line([(70, y), (190 - (y - 82) * 2, y)], (78, 82, 102, 255), 3)
    return c.out()


def bigcap():
    c = Cell(150, 190)
    g = Image.new("RGBA", c.im.size, (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse([24 * SS, 140 * SS, 146 * SS, 188 * SS], fill=(0, 0, 0, 120))
    c.im = Image.alpha_composite(c.im, g.filter(ImageFilter.GaussianBlur(6 * SS)))
    c.d = ImageDraw.Draw(c.im)
    c.rrect(20, 34, 122, 172, 18, (40, 84, 176, 255), 3)
    c.d.rounded_rectangle([88 * SS, 40 * SS, 119 * SS, 168 * SS], 12 * SS, fill=(26, 54, 126, 255))
    c.d.rectangle([22 * SS, 60 * SS, 40 * SS, 150 * SS], fill=(206, 214, 234, 255))
    c.ell(71, 36, 51, 20, (190, 198, 216, 255), 3)
    c.line([(46, 36), (96, 36)], (120, 128, 150, 255), 3)
    c.line([(71, 24), (71, 48)], (120, 128, 150, 255), 3)
    return c.out()


def floor(size=768):
    """可無縫拼接的電路板地面：每個元素在 9 個位移各畫一次。"""
    s = 2
    im = Image.new("RGB", (size * s, size * s), (13, 46, 44))
    d = ImageDraw.Draw(im)
    def wrap(fn):
        for ox in (-size, 0, size):
            for oy in (-size, 0, size):
                fn(ox * s, oy * s)
    for _ in range(26):                                    # 深色鋪銅區塊
        x, y, w, h = random.randrange(size), random.randrange(size), random.randrange(60, 220), random.randrange(40, 160)
        col = random.choice([(14, 50, 47), (12, 43, 42), (15, 52, 48)])
        wrap(lambda ox, oy: d.rounded_rectangle([x * s + ox, y * s + oy, (x + w) * s + ox, (y + h) * s + oy], 10 * s, fill=col))
    for _ in range(16):                                    # 走線（刻意稀疏、低對比，地面不搶戲）：水平／垂直／45 度
        x, y = random.randrange(size), random.randrange(size)
        pts = [(x, y)]
        for _k in range(random.randrange(2, 5)):
            dx, dy = random.choice([(1, 0), (0, 1), (1, 1), (1, -1), (-1, 0), (0, -1)])
            L = random.randrange(40, 180)
            x, y = x + dx * L, y + dy * L
            pts.append((x, y))
        col = random.choice([(20, 66, 60), (18, 60, 56), (22, 70, 62)])
        w = random.choice([3, 3, 4])
        def tr(ox, oy, pts=pts, col=col, w=w):
            p = [(px * s + ox, py * s + oy) for px, py in pts]
            d.line(p, fill=col, width=w * s, joint="curve")
            for px, py in (p[0], p[-1]):
                r = (w + 5) * s
                d.ellipse([px - r, py - r, px + r, py + r], fill=(58, 84, 66))
                d.ellipse([px - r * 0.45, py - r * 0.45, px + r * 0.45, py + r * 0.45], fill=(10, 30, 30))
        wrap(tr)
    for _ in range(14):                                    # 小過孔
        x, y = random.randrange(size), random.randrange(size)
        wrap(lambda ox, oy: d.ellipse([x * s + ox - 5 * s, y * s + oy - 5 * s, x * s + ox + 5 * s, y * s + oy + 5 * s], fill=(30, 70, 66), outline=(8, 28, 28), width=2 * s))
    for _ in range(0):                                     # 貼片小零件（先關掉）
        x, y = random.randrange(size), random.randrange(size)
        w, h = random.choice([(26, 14), (14, 26)])
        col = random.choice([(30, 32, 42), (120, 84, 52)])
        def smd(ox, oy, x=x, y=y, w=w, h=h, col=col):
            d.rectangle([x * s + ox, y * s + oy, (x + w) * s + ox, (y + h) * s + oy], fill=(190, 194, 208))
            if w > h:
                d.rectangle([(x + 6) * s + ox, y * s + oy, (x + w - 6) * s + ox, (y + h) * s + oy], fill=col)
            else:
                d.rectangle([x * s + ox, (y + 6) * s + oy, (x + w) * s + ox, (y + h - 6) * s + oy], fill=col)
        wrap(smd)
    return im.resize((size, size), Image.LANCZOS)


def hue(im, shift, sat=1.0):
    """把整張圖的色相平移（0..255），保留透明度。用來從既有造型變出新怪。"""
    a = im.getchannel("A")
    h, s, v = im.convert("RGB").convert("HSV").split()
    h = h.point(lambda x: (x + shift) % 256)
    s = s.point(lambda x: min(255, int(x * sat)))
    out = Image.merge("HSV", (h, s, v)).convert("RGB")
    out.putalpha(a)
    return out


def main():
    cells = {"shadow": shadow(), "glow": glow_dot(), "gem": gem(), "bomb": bomb(), "coil": coil(), "chip": chip(), "bigcap": bigcap()}
    for name, fn in (("led", led), ("res", resistor), ("cap", capacitor), ("brute", brute)):
        for ph in (0, 1):
            cells["%s%d" % (name, ph)] = fn(ph)
    for ph in (0, 1):
        cells["sht%d" % ph] = hue(cells["led%d" % ph], 85)          # 綠色：會射擊
        cells["chg%d" % ph] = hue(cells["cap%d" % ph], 150, 1.2)    # 橘紅：會衝撞
        cells["bossA%d" % ph] = hue(cells["brute%d" % ph], 140, 1.2)
        cells["bossB%d" % ph] = hue(cells["brute%d" % ph], 205, 1.2)
        cells["bossC%d" % ph] = hue(cells["brute%d" % ph], 60, 1.3)
    for k in ("blade", "tesla", "bomb", "laser", "speed", "hp", "magnet", "haste", "power", "repair", "skull"):
        cells["i_" + k] = icon(k)
    W = 1024
    x = y = row = 0
    pos = {}
    for name, im in sorted(cells.items(), key=lambda kv: -kv[1].size[1]):
        if x + im.size[0] + 2 > W:
            x, y, row = 0, y + row + 2, 0
        pos[name] = (x, y, im.size[0], im.size[1])
        x += im.size[0] + 2
        row = max(row, im.size[1])
    H = 1 << (y + row - 1).bit_length()
    atlas = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for name, im in cells.items():
        atlas.paste(im, pos[name][:2])
    out = ROOT / "assets/swarm"
    out.mkdir(parents=True, exist_ok=True)
    atlas.save(out / "atlas.png")
    floor().save(out / "floor.png")
    lines = ["class_name SwarmFrames", "extends RefCounted", "## 由 tools/build_swarm_art.py 產生，請勿手改。圖集 assets/swarm/atlas.png 的區域。", "", "const R := {"]
    for name in sorted(pos):
        lines.append('\t"%s": Rect2(%d, %d, %d, %d),' % ((name,) + pos[name]))
    lines.append("}")
    (ROOT / "scripts/swarm/swarm_frames.gd").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("atlas %dx%d, %d sprites" % (W, H, len(pos)))
    if "--preview" in sys.argv:
        bg = Image.new("RGBA", atlas.size, (20, 60, 56, 255))
        bg.alpha_composite(atlas)
        bg.save(sys.argv[sys.argv.index("--preview") + 1])


if __name__ == "__main__":
    main()
