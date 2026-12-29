import type { Page } from "../look"
import { sleep } from "../look"

/// What stands in a part of the window: how much of it is red, and how wide the picture is at half its height, both from 0 to 1.
async function seen(p: Page, sel: string, from = 0, to = 1): Promise<{ red: number; wide: number }> {
  const clip = await p.eval(`(() => { const r = document.querySelector(${JSON.stringify(sel)}).getBoundingClientRect(); return { x: r.left + scrollX, y: r.top + scrollY + r.height * ${from}, width: r.width, height: r.height * ${to - from}, scale: 1 } })()`)
  const { data } = await p.send("Page.captureScreenshot", { format: "png", clip })
  return p.eval(`(async () => {
    const i = await createImageBitmap(await (await fetch("data:image/png;base64,${data}")).blob()), x = new OffscreenCanvas(i.width, i.height).getContext("2d")
    x.drawImage(i, 0, 0)
    const d = x.getImageData(0, 0, i.width, i.height).data
    let red = 0, wide = 0
    for (let k = 0; k < d.length; k += 4) if (d[k] > 90 && d[k] > 2 * d[k + 1]) red++
    for (let c = 0; c < i.width; c++) { let lit = 0; for (let r = -8; r < 8; r++) lit = Math.max(lit, d[((i.height >> 1) + r) * i.width * 4 + c * 4]); if (lit > 60) wide++ }
    return { red: red / (i.width * i.height), wide: wide / i.width }
  })()`)
}

// Reads the words, takes both commands, squeezes the bag with a finger and with the keyboard, and reads on until the level falls.
export default async (p: Page) => {
  const shown = `document.querySelector(".x-hero .one-of > :not(.away)").innerText.replace(/\\s+/g, " ")`, keys = `document.querySelector(".x-hero .keys").getBoundingClientRect().top + scrollY`
  const scale = `new DOMMatrix(getComputedStyle(document.querySelector(".x-hero .label")).transform).a`
  await p.scroll(0)
  await p.until(`getComputedStyle(document.querySelector(".x-hero .still")).display === "none"`)
  await sleep(900)
  await p.picture()
  p.equal(await p.eval(`[...document.querySelectorAll("h1 > :not(:has([aria-hidden]))")].map(e => e.textContent).join("|")`), "Roblox Transfusion", "the name")

  // The two commands: the box and what is below it stay where they are.
  await p.eval(`navigator.clipboard.writeText = async t => { window.__copied = t }`)
  const before = await p.eval<number>(keys)
  await p.click("#start-tab-1")
  await p.until(`${shown}.includes("git clone https://github.com/HortonSoftware/roblox-transfusion cd roblox-transfusion blood run -- new harbour")`, 2000)
  p.equal(await p.eval(keys), before, "the place of the keys")
  await p.click(".x-hero .one-of > :not(.away) .box")
  await p.until(`document.querySelector(".x-hero .one-of > :not(.away) .copied").checkVisibility({ visibilityProperty: true })`, 1000)
  p.equal(await p.eval("window.__copied"), "git clone https://github.com/HortonSoftware/roblox-transfusion\ncd roblox-transfusion\nblood run -- new harbour", "what was copied")
  await sleep(330)
  await p.picture("copied", ".x-hero .start")
  await p.eval(`document.querySelector("#start-tab-1").focus()`)
  await p.key("ArrowLeft")
  await p.until(`${shown}.includes("and read its guide.")`, 2000)
  await p.until(`!document.querySelector("[data-copied]")`, 4000)

  // The bag gives way for as long as it is pressed.
  await p.eval(`document.querySelector(".x-hero .squeeze").scrollIntoView({ block: "center", behavior: "instant" })`)
  await sleep(500)
  const rest = await seen(p, ".x-hero .squeeze"), [x, y] = await p.spot(".x-hero .squeeze", 0.2, 0.55)
  const touch = p.kind === "phone"
  await (touch ? p.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x, y }] }) : p.send("Input.dispatchMouseEvent", { type: "mousePressed", x, y, button: "left", clickCount: 1 }))
  // The sentence stands there for a second and a half, and a picture may take as long.
  await p.until(`document.querySelector(".x-hero").innerText.includes("a pulse runs down the line.")`, 1000)
  await sleep(420)
  const pressed = await seen(p, ".x-hero .squeeze")
  await p.picture("pressed", ".x-hero .bag", 60)
  if (!(pressed.wide < rest.wide - 0.08)) p.wrong.push(`pressed, the bag is ${pressed.wide.toFixed(2)} wide, and at rest ${rest.wide.toFixed(2)}`)
  await (touch ? p.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] }) : p.send("Input.dispatchMouseEvent", { type: "mouseReleased", x, y, button: "left", clickCount: 1 }))
  await p.until(`${scale} > 0.97`, 3000)
  await p.eval(`document.querySelector(".x-hero .squeeze").focus({ preventScroll: true })`)
  const up = await p.down(" ")
  await p.until(`${scale} < 0.92`, 2000)
  await up()
  await p.until(`${scale} > 0.97`, 3000)

  // It runs empty while one reads, and is full again at the top.
  const top = await p.eval<number>("scrollY"), above = Math.max(0, top - 200), below = above + (top ? 350 : 60)
  const level = async (y: number) => { await p.scroll(y); await sleep(1500); return (await seen(p, ".x-hero .squeeze", 0, 0.5)).red }
  const full = await level(above), less = await level(below), again = await level(above)
  if (!(less < full - 0.014)) p.wrong.push(`the level does not fall: ${full.toFixed(3)} of it is red, and further down ${less.toFixed(3)}`)
  if (Math.abs(again - full) > 0.012) p.wrong.push(`the level does not come back: ${full.toFixed(3)}, then ${again.toFixed(3)}`)
  await p.scroll(top)

  if (p.kind !== "calm") {
    const b = await p.busy(async () => { for (let i = 0; i < 4; i++) { await p.click(".x-hero .squeeze", 0.3 + 0.1 * i, 0.5); await sleep(450) } })
    const ms = (b.script / b.fps) * 1000
    console.log(`       the bag, squeezed: ${ms.toFixed(1)} ms of script a frame, ${b.fps.toFixed(0)} frames a second, the longest ${b.longest_ms.toFixed(0)} ms`)
    if (ms > 8) p.wrong.push(`the bag needs ${ms.toFixed(1)} ms a frame`)
  }
}
