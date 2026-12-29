// bun site/tools/pictures.ts FOLDER   makes the pictures of the band `yet`: takes these six from FOLDER, screenshots of Roblox Studio, and
//                                     puts them into site/public/roblox/ as webp, 1200 wide and less than 90 KB each
//
// The work is done by a Chrome without a window, in a canvas, so nothing has to be installed.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs"
import { chrome } from "../look"

const WIDE = 1200, MOST = 90_000
/// What it is called on the page, and the screenshot it is made of.
const PICTURES: Record<string, string> = {
  cockpit: "cockpit.jpg", mech: "last-run-in-the-mech.jpg", film: "play-1-the-film-of-the-briefing.jpg", answer: "play-2-the-answer.jpg", shop: "shop-open-before.jpg", starter: "starter.jpg",
}

const from = process.argv[2], to = `${import.meta.dir.replace(/\\/g, "/")}/../public/roblox`
if (!from || !existsSync(from)) { console.error("say where the screenshots are: bun site/tools/pictures.ts FOLDER"); process.exit(1) }
mkdirSync(to, { recursive: true })
const c = await chrome()
try {
  const page = await c.open("data:text/html,<p>pictures</p>", "pictures", "desktop")
  for (const [name, file] of Object.entries(PICTURES)) {
    const made = await page.eval<{ w: number; h: number; q: number; data: string }>(`(async () => {
      const raw = Uint8Array.from(atob("${readFileSync(`${from}/${file}`).toString("base64")}"), c => c.charCodeAt(0))
      const picture = await createImageBitmap(new Blob([raw], { type: "image/jpeg" })), w = ${WIDE}, h = Math.round(picture.height * w / picture.width)
      const canvas = new OffscreenCanvas(w, h), pen = canvas.getContext("2d")
      pen.imageSmoothingQuality = "high"
      pen.drawImage(picture, 0, 0, w, h)
      for (let q = 82; q > 20; q -= 4) {
        const blob = await canvas.convertToBlob({ type: "image/webp", quality: q / 100 })
        if (blob.size > ${MOST}) continue
        const bytes = new Uint8Array(await blob.arrayBuffer())
        let text = ""
        for (let i = 0; i < bytes.length; i += 8192) text += String.fromCharCode(...bytes.subarray(i, i + 8192))
        return { w, h, q, data: btoa(text) }
      }
      throw new Error("too large at any quality")
    })()`)
    const bytes = Buffer.from(made.data, "base64")
    writeFileSync(`${to}/${name}.webp`, bytes)
    console.log(`${String(bytes.length).padStart(7)}  ${made.w} x ${made.h}, quality ${made.q}  ${name}.webp`)
  }
  await page.close()
} finally { await c.end() }
