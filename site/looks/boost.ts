import type { Page } from "../look"
import { sleep } from "../look"

// What the two are apart by, and when the server follows, is the same in the framework's own tests: content.md, exhibit 3.
const LINES = [
  { name: "good", server: "1 step later, 0.05 s", far: "4.5 studs", why: "Ready in 3" },
  { name: "bad", server: "4 steps later, 0.2 s", far: "18 studs", why: "Ready in 3" },
  { name: "no", server: "no. Ready in 1", far: "27.9 studs, right again after 0.35 s", why: "Ready in 2" },
]

export default async (p: Page) => {
  /** Her device, the server, farthest apart. */
  const fact = (i: number) => p.eval<string>(`document.querySelectorAll(".x-boost .facts strong")[${i}].textContent`)
  await p.until(`document.querySelector(".x-boost .track canvas").width > 100`)
  await sleep(500)
  await p.picture("", "#boost")
  const height = await p.eval(`document.querySelector("#boost").offsetHeight`)
  // Every word that the key has said: some of them stand there for a third of a second.
  await p.eval(`(() => { window.__key = []; const see = () => { const t = document.querySelector(".x-boost .go").textContent; if (__key.at(-1) !== t) __key.push(t) }; new MutationObserver(see).observe(document.querySelector(".x-boost"), { subtree: true, childList: true, characterData: true }); see() })()`)
  // Slow, so that pictures can be taken in between.
  if (p.kind !== "calm") {
    await p.click(".x-boost .act")
    for (const [i, { name }] of LINES.entries()) {
      if (i > 0) await p.click(`#boost-tab-${i}`)
      await sleep(300)
      await p.click(".x-boost .go")
      for (let n = 1; n < 6; n++) await p.picture(`${name}-${n}`, "#boost .track", 0)
      await sleep(3500)
    }
    await p.click(".x-boost .act")
    await p.click("#boost-tab-0")
  }
  for (const [i, { name, server, far, why }] of LINES.entries()) {
    if (i > 0) await p.click(`#boost-tab-${i}`)
    await p.says(".x-boost .go", "BOOST")
    await sleep(100)
    await p.eval("window.__key = []")
    // The first and the last by the key, the second by the picture itself.
    if (i === 1) await p.click(".x-boost .track .floor", 0.3, 0.5); else await p.click(".x-boost .go")
    await p.until(`document.querySelectorAll(".x-boost .facts strong")[2].textContent === ${JSON.stringify(far)}`)
    await p.until(`document.querySelectorAll(".x-boost .facts strong")[1].textContent === ${JSON.stringify(server)}`)
    if (p.kind !== "calm") await p.until(`__key.includes(${JSON.stringify(why)})`)
    p.equal([await fact(0), await fact(2)], ["at once", far], `${name}: her device, and farthest apart`)
    p.equal(await p.eval(`document.querySelector("#boost").offsetHeight`), height, `${name}: the height`)
    await p.picture(`${name}`, "#boost")
  }
  if (p.kind === "calm") return
  await p.says(".x-boost .go", "BOOST")
  await p.eval(`document.querySelector("#boost-tab-2").focus()`)
  await p.key("ArrowRight")
  p.equal(await p.eval(`document.querySelector("#boost-tab-0").getAttribute("aria-selected")`), "true", "the first tab after the arrow")
  await p.eval(`document.querySelector(".x-boost .go").focus()`)
  await p.key("Enter")
  await p.says(".x-boost .go", "Ready in 3")
  const b = await p.busy(() => sleep(2000))
  console.log(`       ${b.fps.toFixed(0)} pictures a second, ${(b.script * 1000 / b.fps).toFixed(1)} ms of script in each, the longest ${b.longest_ms.toFixed(0)} ms`)
}
