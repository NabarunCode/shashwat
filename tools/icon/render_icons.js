// Renders the launcher icon from the SVGs in this folder into the Android
// mipmap folders: legacy square icons (Android 7 and older) and adaptive icon
// layers (Android 8+, which phones such as Samsung mask to their own shape).
// Usage: node tools/icon/render_icons.js   (needs Playwright with Chromium)
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');

const here = __dirname;
const res = path.join(here, '..', '..', 'android', 'app', 'src', 'main', 'res');
const densities = { mdpi: 1, hdpi: 1.5, xhdpi: 2, xxhdpi: 3, xxxhdpi: 4 };

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage();
  async function render(file, px, out) {
    const svg = fs.readFileSync(path.join(here, file), 'utf8');
    await page.setViewportSize({ width: px, height: px });
    await page.setContent(
      `<html><body style="margin:0;background:transparent">` +
        `<div style="width:${px}px;height:${px}px">${svg.replace(
          /width="512" height="512"/,
          `width="${px}" height="${px}"`,
        )}</div></body></html>`,
    );
    await page.screenshot({ path: out, omitBackground: true });
  }
  for (const [name, scale] of Object.entries(densities)) {
    const dir = path.join(res, `mipmap-${name}`);
    fs.mkdirSync(dir, { recursive: true });
    await render('icon.svg', 48 * scale, path.join(dir, 'ic_launcher.png'));
    // Adaptive layers are 108dp; the launcher shows the middle 72dp.
    await render('background.svg', 108 * scale, path.join(dir, 'ic_launcher_background.png'));
    await render('foreground.svg', 108 * scale, path.join(dir, 'ic_launcher_foreground.png'));
  }
  await browser.close();
})();
