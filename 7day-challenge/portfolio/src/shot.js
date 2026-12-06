const { chromium } = require('playwright'); const path = require('path');
(async () => {
  const b = await chromium.launch();
  const pg = await b.newPage({ viewport: { width: 1080, height: 1350 } });
  for (const n of ['case1', 'case2', 'case3']) {
    await pg.goto('file://' + path.resolve(__dirname, n + '.html')); await pg.waitForTimeout(200);
    const h = await pg.evaluate(() => document.body.scrollHeight);
    console.log(n, 'height', h);
    await pg.screenshot({ path: path.resolve(__dirname, '..', n + '.png') });
  }
  await b.close();
})();
