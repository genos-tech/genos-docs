// Draws gallery pictures 1 and 3 (1270x760) from the product views that capture.mjs photographs.
//
//   GENOS_PLATFORM_DIR=... node gallery.mjs [folder with agent-work.png and decisions.png]
//
// Uses the Playwright of genos-platform/video. The headline font is Nimbus Sans (Helvetica).
// Pictures 2, 4, 5 and the logo were drawn on 2026-12-19 and are unchanged; the script for them
// is in this file's history.
import fs from "node:fs";
import path from "node:path";

const platform = process.env.GENOS_PLATFORM_DIR;
if (!platform) throw new Error("Set GENOS_PLATFORM_DIR to a genos-platform checkout");
const { chromium } = await import(
    path.join(platform, "video/node_modules/playwright-core/index.mjs")
);

const OUT = path.join(import.meta.dirname, "2027-01-12");
const SHOTS = path.resolve(process.argv[2] || path.join(import.meta.dirname, "shots"));
const url = (file) => `data:image/png;base64,${fs.readFileSync(file).toString("base64")}`;

const PICTURES = [
    [
        "1-headline",
        "Your work<br>organizes <b>itself</b>.",
        "Genos helps keep it organized. Tested most with Claude Code and the Genos plugin.",
        "agent-work",
        -14, // lifts the view so that the first row under "Active now" says who
    ],
    [
        "3-reason",
        "A decision keeps<br>its <b>reason</b>.",
        "Open the note and read why, not only what.",
        "decisions",
        0,
    ],
];

const html = (headline, line, shot, lift) => `<!doctype html><meta charset=utf-8><style>
*{box-sizing:border-box;margin:0}
body{width:1270px;height:760px;overflow:hidden;position:relative;font-family:"Nimbus Sans","Helvetica Neue",Arial,sans-serif;color:#1c1730;background:linear-gradient(120deg,#fff 0%,#f4edff 60%,#e6d8ff 100%)}
h1{position:absolute;left:64px;top:58px;font-size:54px;line-height:1.12;letter-spacing:-1px;font-weight:700}h1 b{color:#7822d0}
p{position:absolute;left:66px;top:194px;font-size:25px;color:#5b5675}
.l{position:absolute;right:60px;top:56px;width:92px;height:92px;mix-blend-mode:multiply}
.c{position:absolute;left:64px;right:64px;top:254px;bottom:0;display:flex;justify-content:center}
.f{overflow:hidden;border-radius:18px 18px 0 0;box-shadow:0 18px 60px rgba(60,20,120,.22);background:#fff;border:1px solid #e0d4f5;border-bottom:0;height:520px}
.f img{display:block;width:1142px}
</style><h1>${headline}</h1><p>${line}</p>
<img class=l src="${url(path.join(OUT, "logo-240.png"))}">
<div class=c><div class=f><img style="margin-top:${lift}px" src="${url(path.join(SHOTS, `${shot}.png`))}"></div></div>`;

const browser = await chromium.launch({ executablePath: process.env.CHROME_PATH });
const page = await browser.newPage({ viewport: { width: 1270, height: 760 } });
for (const [name, headline, line, shot, lift] of PICTURES) {
    await page.setContent(html(headline, line, shot, lift), { waitUntil: "load" });
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: path.join(OUT, `${name}.png`) });
}
await browser.close();
