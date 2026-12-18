"""組版並輸出《電子元件手冊》PDF。

流程:
  1. figures.py 產生所有 SVG 圖
  2. 讀取 content/*.html 章節,自動編號 (章 N、節 N.k) 並產生目錄
  3. 第一次輸出 PDF,在每個標題埋入隱形標記,掃描標記取得頁碼
  4. 把頁碼填回目錄,第二次輸出正式 PDF
  5. 用 pypdf 加上 PDF 書籤 (左側導覽) 與文件資訊

用法:python3 build.py
需求:fonts-noto-cjk、matplotlib、schemdraw、pypdf、pypdfium2、Node.js + playwright
"""
import datetime as dt
import html
import re
import subprocess
import sys
import urllib.parse
from pathlib import Path

import pypdfium2 as pdfium
from pypdf import PdfReader, PdfWriter

import json

import figures

ROOT = Path(__file__).parent
BUILD = ROOT / "build"
DIST = ROOT / "dist"
OUTPUT = DIST / "electronic-components-handbook-sample.pdf"

TITLE = "電子元件手冊"
SUBTITLE = "元件原理篇 — 樣本版"
VERSION = "v0.1 樣本"
TODAY = dt.date.today().isoformat()


def load_chapters():
    """讀取章節檔,回傳 [(章號, 中文名, 英文名, 內文, [(id, 節名)]), ...]。"""
    chapters = []
    for n, f in enumerate(sorted((ROOT / "content").glob("*.html")), start=1):
        src = f.read_text(encoding="utf-8")
        m = re.search(r'<section class="chapter" data-title="([^"]+)" data-en="([^"]+)">', src)
        if not m:
            sys.exit(f"{f.name}: 缺少 <section class=\"chapter\" data-title=… data-en=…>")
        secs = re.findall(r'<h2 id="([^"]+)">(.*?)</h2>', src)
        chapters.append((n, m.group(1), m.group(2), src, secs))
    return chapters


def render_html(chapters, pages=None, markers=True):
    """組出完整 HTML。pages:{錨點 id: 頁碼},第一輪為 None。"""
    def mk(key):
        return f'<span class="mk">@@{key}@@</span>' if markers else ""

    def pg(key):
        return str(pages.get(key, "")) if pages else ""

    toc = []
    body = []
    for n, title, en, src, secs in chapters:
        cid = f"ch{n}"
        toc.append(f'<li class="l1"><a href="#{cid}">第 {n} 章&emsp;{title}</a>'
                   f'<span class="dots"></span><span class="pg">{pg(cid)}</span></li>')
        # 章首
        head = (f'<section class="chapter" id="{cid}" style="counter-set: chap {n}">'
                f'<div class="chapter-head"><div class="no">第 {n} 章</div>'
                f'<h1>{mk(cid)}{title}</h1><div class="en">{en.title()}</div></div>')
        src = re.sub(r'<section class="chapter"[^>]*>', head, src, count=1)
        # 節自動編號
        for k, (sid, stitle) in enumerate(secs, start=1):
            toc.append(f'<li class="l2"><a href="#{sid}">{n}.{k} {stitle}</a>'
                       f'<span class="dots"></span><span class="pg">{pg(sid)}</span></li>')
            src = src.replace(f'<h2 id="{sid}">{stitle}</h2>',
                              f'<h2 id="{sid}">{mk(sid)}<span class="secno">{n}.{k}</span>{stitle}</h2>', 1)
        body.append(src)

    # 附錄:圖片來源(從各章 .photos 圖組自動整理,授權資料取自 photos/credits.json)
    credits = json.loads((ROOT / "photos" / "credits.json").read_text(encoding="utf-8"))
    rows = []
    for *_, src, _secs in chapters:
        for fig in re.findall(r'<figure class="photos">.*?</figure>', src, flags=re.S):
            no = re.search(r"照片 (\d+-\d+)", fig).group(1)
            for name, label in re.findall(r'src="photos/(\w+)\.jpg"[^>]*>\s*<span>(.*?)</span>', fig):
                c = credits[name]
                rows.append(f"<tr><td>{no}</td><td>{label}</td><td>{html.escape(c['artist'])}</td>"
                            f"<td>{c['license']}</td><td class='url'>{html.escape(urllib.parse.unquote(c['page']).replace('_', ' '))}</td></tr>")
    toc.append(f'<li class="l1"><a href="#credits">附錄&emsp;圖片來源</a>'
               f'<span class="dots"></span><span class="pg">{pg("credits")}</span></li>')
    body.append(f"""<section class="appendix" id="credits"><h1>{mk('credits')}附錄&emsp;圖片來源</h1>
<p>書中的實物照片取自 Wikimedia Commons,依各檔案標示的授權使用:CC0 與 Public domain 無使用限制;CC BY 須標示作者與授權;CC BY-SA 另要求衍生作品以相同授權釋出;FAL (Free Art License) 的要求與 CC BY-SA 相近。照片經縮小,並在版面中裁切顯示,未做其他修改。其餘插圖均為本手冊自繪。</p>
<table class="credits"><thead><tr><th>照片</th><th>內容</th><th>作者</th><th>授權</th><th>來源頁面</th></tr></thead>
<tbody>{''.join(rows)}</tbody></table></section>""")

    toc_html = f"""
<section class="toc" id="toc"><h1>{mk('toc')}目錄</h1><ol>{''.join(toc)}</ol>
<div class="howto"><h3>編寫說明</h3>
<p>每一章從元件的外觀與符號講起,接著是原理、datasheet 參數、種類比較、應用電路,最後是失效模式與設計時容易出錯的地方。章末附本章公式整理,方便列印後放在工作檯查閱。</p>
<p>圖中標示「示意」的曲線只表示典型趨勢,表格中的數值也只是常見範圍,實際設計請以所用料號的 datasheet 為準。</p></div>
</section>"""

    cover = f"""
<section class="cover">
  <div class="top">內部教材</div>
  <h1>{TITLE}</h1>
  <div class="sub">{SUBTITLE}</div>
  <div class="rule"></div>
  <div class="contents">{'<br>'.join(f'第 {n} 章&emsp;{t}' for n, t, *_ in chapters)}</div>
  <div class="meta">{VERSION}<br>{TODAY}</div>
</section>"""

    page = ('<!DOCTYPE html><html lang="zh-Hant"><head><meta charset="utf-8">'
            f'<title>{TITLE}</title><link rel="stylesheet" href="style.css"></head><body>{{}}</body></html>')
    return page.format(cover), page.format(toc_html + "".join(body))


def to_pdf(html_text, pdf_path, mode="body"):
    html_path = ROOT / "_handbook.html"  # 放在根目錄,讓 style.css 與 build/fig 的相對路徑成立
    html_path.write_text(html_text, encoding="utf-8")
    subprocess.run(["node", str(ROOT / "render.js"), str(html_path), str(pdf_path),
                    mode, f"{VERSION} · {TODAY}"], check=True)
    html_path.unlink()


def find_markers(pdf_path):
    """掃描每頁文字,找出 @@key@@ 標記所在頁碼 (1 起算)。"""
    pages = {}
    doc = pdfium.PdfDocument(str(pdf_path))
    for i in range(len(doc)):
        text = doc[i].get_textpage().get_text_range()
        for key in re.findall(r"@@([\w-]+)@@", text):
            pages.setdefault(key, i + 1)
    doc.close()
    return pages


def merge_with_outline(cover_pdf, body_pdf, chapters, pages, out_path):
    """封面 + 內文合併,並加上書籤。內文頁碼從目錄頁起算為第 1 頁(與頁尾一致)。"""
    writer = PdfWriter()
    writer.append(str(cover_pdf))
    off = len(writer.pages) - 1  # 書籤用 0 起算的實際頁索引
    writer.append(str(body_pdf))
    writer.add_outline_item("封面", 0)
    writer.add_outline_item("目錄", pages["toc"] + off)
    for n, title, _en, _src, secs in chapters:
        parent = writer.add_outline_item(f"第 {n} 章 {title}", pages[f"ch{n}"] + off)
        for k, (sid, stitle) in enumerate(secs, start=1):
            writer.add_outline_item(f"{n}.{k} {html.unescape(stitle)}", pages[sid] + off, parent=parent)
    writer.add_outline_item("附錄 圖片來源", pages["credits"] + off)
    writer.add_metadata({"/Title": f"{TITLE} — {SUBTITLE}", "/Subject": "電子元件原理", "/Creator": "build.py"})
    writer.page_mode = "/UseOutlines"
    with open(out_path, "wb") as f:
        writer.write(f)


def main():
    print("[1/4] 產生圖表")
    figures.main()
    chapters = load_chapters()
    DIST.mkdir(exist_ok=True)
    pass1, pass2, cover = BUILD / "pass1.pdf", BUILD / "pass2.pdf", BUILD / "cover.pdf"

    print("[2/4] 第一輪排版(取得頁碼)")
    cover_html, body_html = render_html(chapters)
    to_pdf(cover_html, cover, mode="cover")
    to_pdf(body_html, pass1)
    pages = find_markers(pass1)
    expected = {"toc", "credits"} | {f"ch{c[0]}" for c in chapters} | {s for c in chapters for s, _ in c[4]}
    if missing := expected - pages.keys():
        sys.exit(f"找不到標記:{missing}")

    print("[3/4] 第二輪排版(填入目錄頁碼)")
    to_pdf(render_html(chapters, pages, markers=False)[1], pass2)
    if len(PdfReader(str(pass2)).pages) != len(PdfReader(str(pass1)).pages):
        print("  警告:兩輪頁數不同,目錄頁碼可能有誤")

    print("[4/4] 加入書籤")
    merge_with_outline(cover, pass2, chapters, pages, OUTPUT)
    print(f"完成:{OUTPUT}({len(PdfReader(str(OUTPUT)).pages)} 頁)")


if __name__ == "__main__":
    main()
