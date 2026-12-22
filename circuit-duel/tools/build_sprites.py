#!/usr/bin/env python3
"""art_src/volt 的動畫條 → 遊戲用圖集 assets/sprites/volt.png + scripts/arena/volt_frames.gd

處理內容：
  1. 只留主體（去掉 AI 動畫產生的碎片）
  2. 跑步/持槍/受傷：抹掉光刃（原圖光刃在跑步時破裂），被遮住的身體用鄰近顏色補
  3. 跑步：騰空高度壓低，避免看起來在飄
  4. 縮小、裁邊、排成一張圖集，並記錄每格相對腳底原點的位移

用法：python3 tools/build_sprites.py [--preview out.png]     需要 numpy scipy pillow
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
from scipy import ndimage as nd

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "art_src/volt"
W = 640
ORIGIN = (285, 600)       # 原圖中的腳底原點
SCALE = 0.6               # 圖集縮放（遊戲中最大約 230 px 高，再大沒意義）
GROUND = 585              # 跑步時腳著地的 y
FLOAT_KEEP = 0.4          # 騰空高度保留比例

# 動作 → (來源, 格號, 是否抹掉光刃)
CLIPS = {
    "idle":  ("idle_12x640", list(range(12)), False),
    "run":   ("run_24x640", list(range(9, 22)), True),
    "slash": ("slash_16x640", [3, 4, 5, 6, 7, 8, 12, 13, 14, 15], False),
    "shoot": ("slash_16x640", [14], True),
    "hurt":  ("slash_16x640", [5], True),
}


def largest(a):
    lab, n = nd.label(a[..., 3] > 40, np.ones((3, 3)))
    if n > 1:
        sizes = nd.sum_labels(np.ones_like(lab), lab, range(1, n + 1))
        keep = nd.binary_dilation(lab == int(np.argmax(sizes)) + 1, iterations=2)
        a[~keep] = 0
    return a


def blade_mask(a):
    r, g, b, al = [a[..., k].astype(int) for k in range(4)]
    lab, _ = nd.label((al > 40) & (b > 185) & (g > 165) & (b - r > 70), np.ones((3, 3)))
    out = np.zeros(lab.shape, bool)
    for k, s in enumerate(nd.find_objects(lab)):
        comp = lab[s] == k + 1
        y0, y1, x0, x1 = s[0].start, s[0].stop, s[1].start, s[1].stop
        battery = x0 >= 204 and x1 <= 292 and y0 >= 240 and y1 <= 352
        if comp.sum() > 100 and not battery:
            out[s] |= comp
    return out


def strip_blade(a):
    core = blade_mask(a)
    if not core.any():
        return a
    near = nd.binary_dilation(core, iterations=16)
    r, g, b = [a[..., k].astype(int) for k in range(3)]
    halo = near & (b - r > 35) & (g - r > 25) & (b > 110)      # 光刃邊緣的光暈
    m = nd.binary_dilation(core, iterations=5) | nd.binary_dilation(halo, iterations=1)
    solid = (a[..., 3] > 128) & ~m
    disk = np.hypot(*np.ogrid[-20:21, -20:21]) <= 20
    body = nd.binary_closing(np.pad(solid, 24), disk)[24:-24, 24:-24]
    clean = solid & ~(near & (b - r > 25))       # 補色來源避開殘留的青色光暈
    idx = nd.distance_transform_edt(~clean, return_distances=False, return_indices=True)
    fill = a[idx[0], idx[1]].astype(float)
    blur = np.dstack([nd.gaussian_filter(fill[..., k], 3) for k in range(3)])
    a = a.copy()
    inside = m & body
    a[m] = 0
    a[inside, :3] = blur[inside]
    a[inside, 3] = 255
    return a


def main():
    sheets, frames, clips = {}, [], {}
    for name, (src, ids, strip) in CLIPS.items():
        if src not in sheets:
            sheets[src] = np.array(Image.open(SRC / f"{src}.png").convert("RGBA"))
        clips[name] = []
        for i in ids:
            a = sheets[src][:, i * W:(i + 1) * W].copy()
            a = largest(a)
            if strip:
                a = largest(strip_blade(a))
            dy = 0
            if name == "run":
                bottom = np.nonzero((a[..., 3] > 128).any(1))[0].max()
                dy = 600 - GROUND + (GROUND - bottom) * (1 - FLOAT_KEEP)
            im = Image.fromarray(a)
            x0, y0, x1, y1 = im.getbbox()
            im = im.crop((x0, y0, x1, y1))
            # 先乘 alpha 再縮小，避免邊緣發黑
            p = np.array(im).astype(np.float32)
            p[..., :3] *= p[..., 3:] / 255
            size = (max(1, round((x1 - x0) * SCALE)), max(1, round((y1 - y0) * SCALE)))
            ch = [np.array(Image.fromarray(p[..., k]).resize(size, Image.LANCZOS)) for k in range(4)]
            q = np.dstack(ch)
            al = np.clip(q[..., 3:], 0, 255)
            q[..., :3] = np.where(al > 0, q[..., :3] * 255 / np.maximum(al, 1), 0)
            q[..., 3:] = al
            # 透明處填鄰近顏色（線性過濾時不會滲出黑邊）
            ix = nd.distance_transform_edt(al[..., 0] < 8, return_distances=False, return_indices=True)
            q[..., :3] = q[ix[0], ix[1], :3]
            out = Image.fromarray(np.clip(q, 0, 255).astype(np.uint8), "RGBA")
            clips[name].append(len(frames))
            frames.append((out, (x0 - ORIGIN[0]), (y0 + dy - ORIGIN[1])))
    # 排圖集（逐列）
    pad, width = 4, 2048
    x = y = pad
    row = 0
    pos = []
    for im, *_ in frames:
        if x + im.width + pad > width:
            x, y, row = pad, y + row + pad, 0
        pos.append((x, y))
        x += im.width + pad
        row = max(row, im.height)
    atlas = Image.new("RGBA", (width, y + row + pad), (0, 0, 0, 0))
    for (im, *_), p in zip(frames, pos):
        atlas.paste(im, p)
    (ROOT / "assets/sprites").mkdir(parents=True, exist_ok=True)
    atlas.save(ROOT / "assets/sprites/volt.png", optimize=True)
    L = ["class_name VoltFrames", "extends RefCounted",
         "## 由 tools/build_sprites.py 產生，請勿手改。",
         "## FRAMES：[圖集區域, 左上角相對腳底原點的位移（原圖像素，面向右）]", "",
         f"const PX := {1 / SCALE:.4f}      # 圖集 1 px = 原圖幾 px", "const CLIPS := {"]
    L += [f'\t"{k}": {v},' for k, v in clips.items()] + ["}", "const FRAMES := ["]
    for (im, ox, oy), p in zip(frames, pos):
        L.append(f"\t[Rect2({p[0]}, {p[1]}, {im.width}, {im.height}), Vector2({ox}, {oy:.0f})],")
    (ROOT / "scripts/arena/volt_frames.gd").write_text("\n".join(L + ["]", ""]))
    print("atlas", atlas.size, "frames", len(frames))
    if "--preview" in sys.argv:
        cols = 10
        rows = -(-len(frames) // cols)
        o = Image.new("RGBA", (cols * 190, rows * 220), (40, 48, 70, 255))
        for i, (im, ox, oy) in enumerate(frames):
            k = 0.5
            s = im.resize((int(im.width * k / SCALE * .9), int(im.height * k / SCALE * .9)), Image.LANCZOS)
            o.alpha_composite(s, (max(0, int(i % cols * 190 + 80 + ox * k * .9)), max(0, int(i // cols * 220 + 215 + oy * k * .9))))
        o.save(sys.argv[sys.argv.index("--preview") + 1])


main()
