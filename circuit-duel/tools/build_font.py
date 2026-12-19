"""裁剪 Noto Sans TC，只保留遊戲實際用到的字（7 MB → 約 100 KB）。

用法（新增或修改翻譯後重跑）：
    pip install fonttools
    python3 tools/build_font.py /path/to/NotoSansTC-Medium.ttf

原始字型：Google Fonts「Noto Sans TC」(SIL OFL 1.1，授權見 assets/fonts/OFL.txt)。
收字範圍：scripts/ 下所有 .gd 字串常值裡的非 ASCII 字元 + ASCII + Latin-1 + 常用標點。
玩家自己輸入的中文武器名若有罕見字：桌機/手機會用系統字型補字（見 main.gd），網頁版則可能顯示方框。
"""
import pathlib, re, sys
from fontTools import subset

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "assets/fonts/NotoSansTC-Game.ttf"

# 預先收的字：ASCII、Latin-1、全形標點、常見符號
EXTRA = "".join(chr(c) for c in range(0x20, 0x7F)) + "".join(chr(c) for c in range(0xA0, 0x100))
EXTRA += "Ω²³·–—•…‘’“”、。，：；！？（）「」『』〈〉《》【】～％＋－×÷→←↑↓"


def main() -> None:
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    chars = set(EXTRA)
    for p in (ROOT / "scripts").rglob("*.gd"):
        # 只看字串常值，不收註解裡的中文
        for lit in re.findall(r'"(?:[^"\\\n]|\\.)*"', p.read_text(encoding="utf-8")):
            chars.update(ch for ch in lit if ord(ch) > 0x7F)
    chars = {c for c in chars if c.isprintable()}
    opts = subset.Options()
    opts.layout_features = ["*"]
    opts.name_IDs = ["*"]
    opts.notdef_outline = True
    font = subset.load_font(sys.argv[1], opts)
    sub = subset.Subsetter(opts)
    sub.populate(text="".join(sorted(chars)))
    sub.subset(font)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    subset.save_font(font, str(OUT), opts)
    print(f"{len(chars)} chars -> {OUT.relative_to(ROOT)} ({OUT.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
