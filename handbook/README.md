# 電子元件手冊(元件原理篇)

給自己與內部同事參考的元件原理手冊,輸出為 A4 PDF。目前為樣本版,收錄 **電阻**、**電容** 兩章。

成品:[`dist/electronic-components-handbook-sample.pdf`](dist/electronic-components-handbook-sample.pdf)

## 目錄結構

```
handbook/
├── content/            # 章節內文(每章一個 HTML 檔,依檔名排序)
│   ├── 01-resistor.html
│   └── 02-capacitor.html
├── figures.py          # 產生所有圖表(matplotlib 曲線、schemdraw 電路圖)
├── style.css           # 版面樣式
├── render.js           # Chromium 輸出 PDF(頁首頁尾)
├── build.py            # 主程式:圖表 → 組版 → 兩輪排版取頁碼 → 書籤
└── dist/               # 輸出的 PDF
```

## 重新產生 PDF

```bash
sudo apt-get install -y fonts-noto-cjk
```

```bash
pip install matplotlib schemdraw pypdf pypdfium2
```

```bash
npm install playwright && npx playwright install chromium
```

```bash
python3 build.py
```

## 新增一章

1. 在 `content/` 新增 `03-xxx.html`,最外層為 `<section class="chapter" data-title="電感" data-en="INDUCTOR">`。
2. 每節用 `<h2 id="唯一id">節名</h2>`,章節編號、目錄、頁碼、書籤都會自動產生。
3. 新圖表寫在 `figures.py`,並加入 `ALL` 清單;內文以 `build/fig/<名稱>.svg` 引用。
4. 可用的版面元件:`.lead`(定義)、`.formula`(公式)、`.box.tip / .warn / .ex`(提示/誤解/範例)、`.cheat`(本章公式整理)。

每章依固定順序編排:一句話定義 → 符號與外觀 → 工作原理 → 關鍵參數 → 種類比較 → 典型應用 → 失效模式 → 設計注意事項 → 本章公式整理。

## 實物照片

- `photos/*.jpg`:取自 Wikimedia Commons 的免費授權照片(CC0 / Public domain / CC BY / CC BY-SA),已縮到 900 px 以內。
- `photos/credits.json`:每張照片的原檔名、作者、授權、來源頁面。
- 章節內用 `<figure class="photos">` 排成 4 欄圖組,每格 `<div><img src="photos/xxx.jpg"><span>說明</span></div>`,圖說以「照片 N-k」開頭。
- `build.py` 會從各章的照片圖組自動整理出書末「附錄 圖片來源」。新增照片時,務必同時在 `credits.json` 補上授權資料,否則組版會失敗。
