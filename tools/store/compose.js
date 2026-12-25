// Puts each screen from tools/store/screens_test.dart in a phone frame with a
// short caption: 1080 x 1920, 24-bit PNG, the shape Google Play asks for.
// The caption stays inside the top 20% (Google's limit for added text).
const { chromium } = require('playwright');
const { execFileSync } = require('child_process');
const fs = require('fs');
const path = require('path');

const root = path.resolve(__dirname, '../..');
const raw = path.join(root, 'build/store/raw');
const out = path.join(root, 'build/store');
const W = 1080, H = 1920, TOP = 345, CAPTION_LIMIT = 0.2 * H;

// file, verse whose picture tints the background, caption, theme, language
const shots = [
  ['1-daily', '2.47', 'One verse<br>of the Gita a day', 'light', 'en'],
  ['2-listen', '5.10', 'Listen, and follow<br>every word', 'light', 'en'],
  ['3-night', '6.19', 'Calm to read<br>at night', 'dark', 'en'],
  ['4-bengali', '10.20', 'বাংলায় গীতা,<br>বড় হরফে', 'light', 'bn'],
  ['5-hindi', '9.26', 'गीता, सरल<br>हिन्दी में', 'light', 'hi'],
  ['6-feelings', '6.40', 'A verse for<br>how you feel', 'light', 'en'],
  ['7-chapters', '16.24', 'All 18 chapters,<br>all 700 verses', 'light', 'en'],
  ['8-sanskrit', '10.41', 'The Sanskrit,<br>always with you', 'light', 'en'],
];

const file = (p) => 'file://' + path.join(root, p);
const html = ([name, verse, caption, theme, lang]) => `<!doctype html><html lang="${lang}"><style>
@font-face{font-family:Gotu;src:url(${file('assets/fonts/Gotu-Regular.ttf')})}
@font-face{font-family:Siliguri;src:url(${file('assets/fonts/HindSiliguri-SemiBold.ttf')})}
@font-face{font-family:HindUI;src:url(${file('assets/fonts/Hind-SemiBold.ttf')})}
*{box-sizing:border-box;margin:0}
body{width:${W}px;height:${H}px;overflow:hidden;position:relative;background:#F5EFE3;color:#0F2E30}
body.dark{background:#0A2226;color:#FFF1D2}
.tint{position:absolute;inset:-160px;background:url(${file(`assets/cards/${verse}.webp`)}) center/cover;filter:blur(70px) saturate(1.25)}
.veil{position:absolute;inset:0;background:linear-gradient(#F5EFE3F2 0%,#F5EFE3E6 18%,#F5EFE366 55%,#F5EFE326 100%)}
.dark .veil{background:linear-gradient(#0A2226F2 0%,#0A2226E6 18%,#0A222699 55%,#0A222680 100%)}
h1{position:absolute;left:0;right:0;top:0;height:${TOP}px;display:flex;align-items:center;justify-content:center;
 text-align:center;font:400 104px/1.14 Gotu;padding-top:14px}
h1:lang(bn){font:600 100px/1.24 Siliguri}
h1:lang(hi){font-size:104px;line-height:1.3}
.phone{position:absolute;left:50%;top:${TOP}px;transform:translateX(-50%);width:848px;height:1544px;padding:12px;
 border-radius:78px;background:#10282B;box-shadow:0 40px 90px #0B2A2D59,0 6px 18px #0B2A2D40}
.dark .phone{background:#2B4A4E;box-shadow:0 40px 90px #0009}
.screen{position:relative;width:824px;height:1520px;border-radius:66px;overflow:hidden}
.screen img{display:block;width:824px;height:1520px}
.bar{position:absolute;top:0;left:52px;right:48px;height:68px;display:flex;align-items:center;justify-content:space-between;
 font:600 28px/1 HindUI;color:#0F2E30}
.dark .bar{color:#FFF}
.cam{position:absolute;top:20px;left:50%;width:28px;height:28px;margin-left:-14px;border-radius:50%;background:#0B1516}
.home{position:absolute;bottom:12px;left:50%;width:220px;height:7px;margin-left:-110px;border-radius:4px;background:#0F2E30;opacity:.75}
.dark .home{background:#FFF}
</style><body class="${theme}"><div class="tint"></div><div class="veil"></div><h1 lang="${lang}"><span>${caption}</span></h1>
<div class="phone"><div class="screen"><img src="file://${raw}/${name}.png">
<div class="bar"><span>9:00</span><svg width="122" height="30" viewBox="0 0 122 30" fill="currentColor">
<path d="M17 26 L1 9 a23 23 0 0 1 32 0z"/><path d="M68 3 V26 H44z"/><rect x="82" y="4" width="32" height="22" rx="6"/><rect x="115" y="11" width="4" height="8" rx="2"/></svg></div>
<div class="cam"></div><div class="home"></div></div></div></body></html>`;

(async () => {
  const browser = await chromium.launch();
  const page = await browser.newPage({ viewport: { width: W, height: H } });
  for (const shot of shots) {
    const tmp = path.join(raw, `${shot[0]}.html`);
    fs.writeFileSync(tmp, html(shot));
    await page.goto('file://' + tmp);
    await page.evaluate(() => document.fonts.ready);
    const box = await page.locator('h1 span').boundingBox();
    if (box.y + box.height > CAPTION_LIMIT || box.x < 60 || box.x + box.width > W - 60) {
      throw new Error(`${shot[0]}: caption leaves its room (${JSON.stringify(box)})`);
    }
    const png = path.join(out, `${shot[0]}.png`);
    await page.screenshot({ path: png });
    // Play refuses an alpha channel.
    execFileSync('python3', ['-c',
      'import sys;from PIL import Image;p=sys.argv[1];m=Image.open(p).convert("RGB");assert m.size==(1080,1920);m.save(p)', png]);
  }
  await browser.close();
  console.log(shots.length, 'pictures in', out);
})();
