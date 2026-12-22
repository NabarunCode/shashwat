// Renders the launcher icon from the SVGs in this folder into the Android
// mipmap folders: legacy square icons (Android 7 and older) and adaptive icon
// layers (Android 8+, which phones such as Samsung mask to their own shape).
// Also the small one-colour logo on the Listen player and the daily reminder
// (D91), cut out of foreground.svg: Android allows only a white shape there.
// So a new logo means: change the SVGs, run this, commit what it writes.
// test/logo_test.dart fails if the SVGs changed and this was not run.
// Usage: node tools/icon/render_icons.js   (needs Playwright with Chromium)
const { chromium } = require('playwright');
const fs = require('fs');
const path = require('path');
const crypto = require('crypto');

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
  // The solid part of the logo as a white shape, cropped, 2 dp of 24 clear on
  // each side. Soft glows (less than 98% solid) are left out.
  async function silhouette(px) {
    const svg = fs.readFileSync(path.join(here, 'foreground.svg'));
    const url = await page.evaluate(
      async ([src, px]) => {
        const im = new Image();
        im.src = src;
        await im.decode();
        const n = 1024;
        const big = document.createElement('canvas');
        big.width = big.height = n;
        const g = big.getContext('2d');
        g.drawImage(im, 0, 0, n, n);
        const d = g.getImageData(0, 0, n, n);
        let x0 = n, y0 = n, x1 = 0, y1 = 0;
        for (let i = 0; i < n * n; i++) {
          const solid = d.data[i * 4 + 3] >= 250;
          d.data.fill(255, i * 4, i * 4 + 3);
          d.data[i * 4 + 3] = solid ? 255 : 0;
          if (!solid) continue;
          const x = i % n, y = Math.floor(i / n);
          x0 = Math.min(x0, x);
          y0 = Math.min(y0, y);
          x1 = Math.max(x1, x);
          y1 = Math.max(y1, y);
        }
        g.putImageData(d, 0, 0);
        const w = x1 - x0 + 1, h = y1 - y0 + 1;
        const k = (px * 20) / 24 / Math.max(w, h);
        const out = document.createElement('canvas');
        out.width = out.height = px;
        const o = out.getContext('2d');
        o.imageSmoothingQuality = 'high';
        o.drawImage(big, x0, y0, w, h, (px - w * k) / 2, (px - h * k) / 2, w * k, h * k);
        return out.toDataURL('image/png');
      },
      [`data:image/svg+xml;base64,${svg.toString('base64')}`, px],
    );
    return Buffer.from(url.split(',')[1], 'base64');
  }
  for (const [name, scale] of Object.entries(densities)) {
    const dir = path.join(res, `mipmap-${name}`);
    fs.mkdirSync(dir, { recursive: true });
    await render('icon.svg', 48 * scale, path.join(dir, 'ic_launcher.png'));
    // Adaptive layers are 108dp; the launcher shows the middle 72dp.
    await render('background.svg', 108 * scale, path.join(dir, 'ic_launcher_background.png'));
    await render('foreground.svg', 108 * scale, path.join(dir, 'ic_launcher_foreground.png'));
    const small = path.join(res, `drawable-${name}`);
    fs.mkdirSync(small, { recursive: true });
    const logo = await silhouette(24 * scale);
    for (const use of ['listen', 'reminder']) {
      fs.writeFileSync(path.join(small, `ic_stat_${use}.png`), logo);
    }
  }
  const made = {};
  for (const f of ['background.svg', 'foreground.svg', 'icon.svg']) {
    made[f] = crypto.createHash('sha256').update(fs.readFileSync(path.join(here, f))).digest('hex');
  }
  fs.writeFileSync(path.join(here, 'rendered.json'), `${JSON.stringify(made, null, 2)}\n`);
  await browser.close();
})();
