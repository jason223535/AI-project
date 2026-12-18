// 用 Chromium 把 HTML 印成 PDF
//   node render.js <in.html> <out.pdf> cover            → 封面:無邊界、無頁首頁尾
//   node render.js <in.html> <out.pdf> body <footer>    → 內文:A4 邊界 + 頁首頁尾
const { chromium } = require('playwright');
const path = require('path');

(async () => {
  const [, , input, output, mode = 'body', footerText = ''] = process.argv;
  const browser = await chromium.launch();
  const page = await browser.newPage();
  await page.goto('file://' + path.resolve(input), { waitUntil: 'networkidle' });
  await page.evaluate(() => document.fonts.ready);

  if (mode === 'cover') {
    await page.pdf({ path: output, format: 'A4', printBackground: true,
                     margin: { top: 0, right: 0, bottom: 0, left: 0 } });
  } else {
    // 注意:樣板寫在 style="…" 屬性內,字型名稱必須用單引號,否則屬性被截斷、文字會縮成極小
    const font = "font-family:'Noto Serif CJK TC',serif;font-size:8px;color:#5e5e5e;";
    await page.pdf({
      path: output,
      format: 'A4',
      printBackground: true,
      margin: { top: '22mm', right: '20mm', bottom: '20mm', left: '22mm' },
      displayHeaderFooter: true,
      headerTemplate: `<div style="${font}width:100%;margin:0 20mm 0 22mm;padding-bottom:4px;display:flex;justify-content:space-between;border-bottom:0.5px solid #b9b9b9;">
          <span>電子元件手冊</span><span>元件原理篇</span></div>`,
      footerTemplate: `<div style="${font}width:100%;margin:0 20mm 0 22mm;display:flex;justify-content:space-between;">
          <span>${footerText}</span><span class="pageNumber"></span><span style="visibility:hidden">${footerText}</span></div>`,
    });
  }
  await browser.close();
})();
