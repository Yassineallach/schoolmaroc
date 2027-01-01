// node capture.js PAGE.html OUT.png SIZE
const { chromium } = require('playwright');
(async () => {
  const [page, out, size] = process.argv.slice(2);
  const browser = await chromium.launch();
  const tab = await browser.newPage({ viewport: { width: +size, height: +size }, deviceScaleFactor: 2 });
  await tab.goto('file://' + page);
  await tab.screenshot({ path: out, omitBackground: true });
  await browser.close();
})();
