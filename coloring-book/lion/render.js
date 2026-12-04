// Render an SVG to PNG at its native size with headless Chromium.
// usage: node render.js in.svg out.png [scale] [clipX clipY clipW clipH]
const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const [inp, out, scaleArg, cx, cy, cw, ch] = process.argv.slice(2);
  const scale = parseFloat(scaleArg || '1');
  const svg = fs.readFileSync(inp, 'utf8');
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: 2550, height: 3300 }, deviceScaleFactor: scale });
  await page.setContent(`<html><body style="margin:0;background:#fff">${svg}</body></html>`);
  const opts = { path: out, omitBackground: false };
  if (cx !== undefined) opts.clip = { x: +cx, y: +cy, width: +cw, height: +ch };
  else opts.clip = { x: 0, y: 0, width: 2550, height: 3300 };
  await page.screenshot(opts);
  await browser.close();
})();
