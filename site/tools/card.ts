// bun site/tools/card.ts STILL   makes public/card.png, the picture of a shared link: the name as bricks in the light of the mech's lamp.
//                                STILL is the press's picture `card`, 1200 x 630 (press/tools/stills.ts prints it)
import { readFileSync, writeFileSync } from "node:fs"
import { chrome } from "../look"

const site = `${import.meta.dir.replace(/\\/g, "/")}/..`, still = process.argv[2]
if (!still) { console.error("say which picture: bun site/tools/card.ts STILL.png"); process.exit(1) }
const data = (f: string, type: string) => `data:${type};base64,${readFileSync(f).toString("base64")}`
/// A word as one brick: a stud over every letter, the letters left out of the ink, and what drips from it.
const brick = (word: string, drips: [number, number, number][] = []) => {
  const C = 103, S = 26, B = 158, w = word.length * C, low = Math.max(0, ...drips.map(d => d[2]))
  const studs = [...word].map((_, i) => `M${i * C + 22} ${S + 2}V7q0-7 7-7h${C - 58}q7 0 7 7v${S - 5}z`).join("")
  const drip = ([x, r, len]: [number, number, number]) => `H${x + r + 20}C${x + r + 4} ${S + B} ${x + r} ${S + B + 12} ${x + r} ${S + B + 30}V${S + B + len - r}a${r} ${r} 0 0 1 ${-2 * r} 0V${S + B + 30}C${x - r} ${S + B + 12} ${x - r - 4} ${S + B} ${x - r - 20} ${S + B}`
  const body = `M10 ${S}H${w - 10}q10 0 10 10V${S + B - 10}q0 10 -10 10${drips.map(drip).join("")}H10q-10 0 -10-10V${S + 10}q0-10 10-10z`
  return `<svg viewBox="0 0 ${w} ${S + B + low + 4}" style="width:${w * 0.5}px"><g filter="url(#worn)"><path d="${studs}${body}" fill="#dc1f3a"/></g>${[...word].map((c, i) => `<text x="${i * C + C / 2}" y="${S + B - 22}" text-anchor="middle" font-size="133" font-family="A" fill="#0a0a0a">${c}</text>`).join("")}</svg>`
}
const html = `<!doctype html><style>
@font-face { font-family:A; src:url(${data(`${site}/public/fonts/anton.woff2`, "font/woff2")}) }
@font-face { font-family:K; src:url(${data(`${site}/public/fonts/openmono-kinky-400.woff2`, "font/woff2")}) }
@font-face { font-family:K; font-weight:700; src:url(${data(`${site}/public/fonts/openmono-brand-700.woff2`, "font/woff2")}) }
body { margin:0; width:1200px; height:630px; overflow:hidden; background:#0a0a0a url(${data(still, "image/png")}); font:400 25px/1.72 K; color:#fff; font-feature-settings:"calt" 0 }
svg { display:block; overflow:visible } .name { position:absolute; left:56px; top:56px; display:grid; gap:12px }
p { position:absolute; left:58px; bottom:46px; margin:0 } .quiet { color:#b4b1ab }
b { position:relative; z-index:0; padding:0 .5ch; color:#0a0a0a; font-weight:700; letter-spacing:.04em; text-transform:uppercase }
b::before { content:""; position:absolute; z-index:-1; inset:-5px 0 -1px; border-radius:3px; background:linear-gradient(#dc1f3a,#dc1f3a) 0 5px/100% calc(100% - 5px) no-repeat, linear-gradient(90deg,transparent 20%,#dc1f3a 20% 80%,transparent 80%) .5ch 0/calc(1ch + .04em) 8px repeat-x; filter:url(#worn) }
</style><svg width="0" height="0" style="position:absolute"><filter id="worn" x="-6%" y="-20%" width="112%" height="140%" color-interpolation-filters="sRGB"><feTurbulence type="fractalNoise" baseFrequency=".055 .085" numOctaves="2" seed="7" result="n"/><feDisplacementMap in="SourceGraphic" in2="n" scale="4.4" xChannelSelector="R" yChannelSelector="G"/></filter></svg>
<div class="name">${brick("ROBLOX")}${brick("TRANSFUSION", [[318, 13, 74], [742, 17, 142], [930, 11, 52]])}</div>
<p>games for Roblox,<br>written in <b>Blood</b><br><span class="quiet">unofficial. free.</span></p>`

const c = await chrome()
try {
  const page = await c.open("about:blank", "card", "desktop")
  await page.send("Emulation.setDeviceMetricsOverride", { width: 1200, height: 630, deviceScaleFactor: 1, mobile: false })
  await page.eval(`(document.open(), document.write(${JSON.stringify(html)}), document.close(), 1)`)
  await page.eval(`Promise.all([...document.fonts].map(f => f.load())).then(() => new Promise(r => setTimeout(r, 400)))`)
  const r = await page.send("Page.captureScreenshot", { format: "png", clip: { x: 0, y: 0, width: 1200, height: 630, scale: 1 } })
  const bytes = Buffer.from(r.data, "base64")
  writeFileSync(`${site}/public/card.png`, bytes)
  console.log(`public/card.png, ${bytes.length} bytes`)
  await page.close()
} finally { await c.end() }
