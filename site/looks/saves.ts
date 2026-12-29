import { type Page, sleep } from "../look"

// Plays the three stories through, then presses at random. On every frame it looks whether somebody has lost or won a credit, or whether
// something was written twice.
export default async (p: Page) => {
  const calm = await p.eval<boolean>(`matchMedia("(prefers-reduced-motion: reduce)").matches`)
  const [reads, game, store] = [1, 2, 3].map(i => `document.querySelector(".x-saves .three > :nth-child(${i}) strong").textContent`) as [string, string, string]
  const count = `document.querySelector(".x-saves .count").textContent`, said = `document.querySelector(".x-saves .when").dataset.t`
  const buy = ".x-saves .three > :nth-child(1) .hands > :nth-child(1)", door = ".x-saves .three > :nth-child(1) .hands > :nth-child(2)", dies = ".x-saves .three > :nth-child(2) .act"
  const way = (i: number) => `.x-saves .ways button:nth-child(${i + 1})`
  const all = `[...document.querySelectorAll(".x-saves .three p, .x-saves .three button")].map(e => (e.disabled ? "off: " : "") + e.textContent + (e.dataset.t ? " / " + e.dataset.t : "")).join(" | ")`
  const until = async (js: string, ms = 8000) => { await p.until(js, ms); if (!(await p.eval<boolean>(js))) console.log(`       not ${js.slice(-60)}: ${await p.eval(all)}`) }
  const RICH = `"200 credits"`, BOUGHT = `"50 credits, Power fists"`
  await p.until(`document.querySelector(".x-saves .line canvas").width > 100`)
  await p.eval(`(() => {
    const bad = window.__bad = [], worth = t => { const m = t.match(/^(\\d+) credits(, Power fists)?$/); return m ? +m[1] + (m[2] ? 150 : 0) : -1 }
    const say = t => { if (!bad.includes(t)) bad.push(t) }
    const top = () => document.querySelector(".x-saves .code").getBoundingClientRect().top - document.querySelector(".x-saves").getBoundingClientRect().top, high = top(), wide = innerWidth
    const look = () => {
      const [, here, holds] = [...document.querySelectorAll(".x-saves .three strong")].map(e => e.textContent), asked = document.querySelector(".x-saves .count").textContent
      if (worth(holds) !== 200) say("in the store: " + holds)
      if (here !== "nothing" && here !== "no server" && worth(here) !== 200) say("in the game: " + here)
      if (/written (twice|\\d)/.test(asked)) say(asked)
      if (innerWidth === wide && document.documentElement.clientWidth > 300 && Math.abs(top() - high) > 1) say("the code moved by " + Math.round(top() - high) + " from " + Math.round(high) + ": " + [...document.querySelectorAll(".x-saves .code, .x-saves .three, .x-saves .line")].map(e => e.className + " " + Math.round(e.getBoundingClientRect().height)).join(", "))
      requestAnimationFrame(look)
    }
    look()
  })()`)

  // It does not answer: one waits outside and reads why. Then it does.
  await until(`${reads}.includes("does not answer") && ${game} === "nothing"`)
  if (!calm) { await until(`${said} === "again: the save"`); await sleep(420) }
  await p.picture("", "#saves")
  await p.click(way(0))
  if (!calm) { await until(`${said} === "here it is"`); await sleep(300); await p.picture("comes", "#saves") }
  await until(`${game} === ${RICH}`)

  // It writes and says that it failed: asked again and again, written once.
  await p.click("#saves-tab-1")
  await until(`${game} === ${RICH}`)
  await until(`!document.querySelector("${buy}").disabled`)
  await p.click(buy)
  await until(`${game} === ${BOUGHT} && ${store} === ${RICH}`)
  await p.picture("bought", "#saves")
  await p.click(door)
  if (!calm) { await until(`/write this$/.test(${said})`); await sleep(420); await p.picture("leaves", "#saves") }
  await until(`${store} === ${BOUGHT} && /asked (twice|\\d+ times), written once/.test(${count})`, 15000)
  if (!calm) await until(`${said} === "that failed"`)
  await p.picture("lies", "#saves")
  await p.click(way(0))
  await until(`${said} === "written" || ${calm}`)
  await p.click(door)
  await until(`${game} === ${BOUGHT}`, 15000)
  // Away and back at once: the first visit is still being saved.
  await p.click(door); await p.click(door)
  await until(`${game} === ${BOUGHT}`, 20000)

  // The server dies before it wrote: what was bought is undone, all of it. Then after it wrote.
  await p.eval(`document.querySelector("#saves-tab-1").focus()`)
  await p.key("ArrowRight")
  await until(`document.querySelector("#saves-tab-2").getAttribute("aria-selected") === "true" && ${game} === ${RICH}`)
  // Right after a write, so that the next one does not come in between.
  await until(`/in 2\\d s/.test(document.querySelector(".x-saves .soon").dataset.t) && !document.querySelector("${buy}").disabled`)
  await p.click(buy)
  await until(`${game} === ${BOUGHT} && ${store} === ${RICH}`, 1000)
  await p.click(dies)
  if (!calm) { await until(`${game} === "no server"`); await sleep(500); await p.picture("dead", "#saves"); await until(`${said} === "another visit has it"`, 20000); await sleep(200); await p.picture("held", "#saves") }
  await until(`${game} === ${RICH}`, 40000)
  await until(`!document.querySelector("${buy}").disabled`)
  await p.click(buy)
  if (calm) await p.click(".x-saves .three > :nth-child(1) .hands > :nth-child(3)")
  await until(`${store} === ${BOUGHT}`, 20000)
  await p.click(dies)
  await until(`${game} === ${BOUGHT}`, 40000)

  if (!calm) {
    const b = await p.busy(() => sleep(4000))
    console.log(`       ${(b.script * 1000 / b.fps).toFixed(2)} ms of script a frame, ${b.fps.toFixed(0)} frames a second, the longest ${b.longest_ms.toFixed(0)} ms`)
  }
  // At random, with a seed, and then in order again.
  let seed = 7
  const pick = (n: number) => { seed = (seed * 48271) % 2147483647; return seed % n }
  for (let i = 0; i < 60; i++) {
    const sel = [buy, door, dies, way(0), way(1), way(2), buy, door][pick(8)]!
    await p.eval(`document.querySelector(${JSON.stringify(sel)}).click()`)
    await sleep(40 + pick(500))
  }
  await p.click(way(0))
  if (await p.eval(`document.querySelector(${JSON.stringify(door)}).textContent === "come back"`)) await p.click(door)
  await until(`/credits/.test(${game}) && ${game} === ${store}`, 60000)
  await until(`__bad.length === 0`, 100)
  // The cabinet itself: hit three times it is what it was.
  await p.eval(`document.querySelector(".x-saves").scrollIntoView()`)
  for (const i of [2, 1, 0]) { await p.click(".x-saves .bang"); await until(`document.querySelector("${way(i)}").ariaPressed === "true"`) }
  if (p.kind === "desktop") {
    await p.send("Emulation.setDeviceMetricsOverride", { width: 860, height: 1100, deviceScaleFactor: 1, mobile: false })
    await sleep(500)
    await p.picture("between", "#saves")
  }
  const bad = await p.eval<string[]>(`__bad`)
  if (bad.length) console.log(`       ${bad.join("\n       ")}`)
}
