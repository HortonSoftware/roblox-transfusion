import type { Page } from "../look"
import { sleep } from "../look"

// Reads the page from top to bottom: a stop at every title, blood as far as one has read, and all of it in the mech before the end.
export default async (p: Page) => {
  const line = `(() => {
    const at = e => { const r = e.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2 + scrollY] }, near = (a, b) => Math.abs(a - b) < 2.5
    const titles = [...document.querySelectorAll(".rail h2")].map(h => h.getBoundingClientRect().top + scrollY + 13), left = document.querySelector(".rail h2").getBoundingClientRect().left
    const stops = [...document.querySelectorAll(".x-drip .stop")].map(g => at(g.querySelector(".rim"))), eye = scrollY + innerHeight * .72
    return { titles: titles.length, stops: stops.length, off: stops.filter((s, i) => !near(s[1], titles[i])).length, gap: Math.round(stops[0]?.[0] - left), full: [...document.querySelectorAll(".x-drip .stop.full")].length, passed: titles.filter(t => t < eye - 40).length }
  })()`
  const holds = async (when: string) => {
    const l = await p.eval(line)
    if (l.stops !== l.titles || l.off) p.wrong.push(`${when}: ${l.stops} stops for ${l.titles} titles, and ${l.off} of them in another place`)
    if (l.full < l.passed) p.wrong.push(`${when}: ${l.full} stops are red, and ${l.passed} titles have been read`)
    return l
  }
  await p.scroll(0)
  await p.until(`document.querySelectorAll(".x-drip .stop").length > 0`)
  await sleep(1300)
  await holds("at the top")
  const high = await p.eval<number>("document.documentElement.scrollHeight - innerHeight")
  for (const [i, part] of [0.3, 0.65].entries()) {
    await p.scroll(high * part)
    await sleep(1300)
    await holds(`at ${part * 100} percent`)
    await p.picture(`${i + 1}`)
  }
  // A page that grows: the line is laid again.
  await p.eval(`document.querySelector(".band, section").style.paddingBottom = "400px"`)
  await sleep(1200)
  await holds("on a longer page")
  await p.eval(`document.querySelector(".band, section").style.paddingBottom = ""`)
  await sleep(600)
  // With the last band in the middle of the window all of it is in the mech.
  if (await p.eval(`!!document.querySelector("#gym .inlet")`)) {
    await p.eval(`(() => { const r = document.querySelector("#gym").getBoundingClientRect(); scrollTo({ top: scrollY + r.top + r.height / 2 - innerHeight / 2 + 2, behavior: "instant" }) })()`)
    await sleep(1300)
    await p.says("#gym", "all of it is in")
    await p.picture("full")
  }
  await p.scroll(1e6)
  await sleep(1600)
  const end = await holds("at the end")
  p.equal(end.full, end.titles, "the number of red stops at the end")
  await p.picture("end")
  if (await p.eval(`!!document.querySelector("#gym .inlet")`)) {
    await p.says("#gym", "all of it is in")
    // Whoever gets in takes the line off, and whoever leaves puts it on again.
    const tail = `parseFloat(document.querySelector(".x-drip .sheath.tail").style.strokeDasharray)`
    const miss = await p.eval<number>(`(() => { const a = document.querySelector(".x-drip .port .rim").getBoundingClientRect(), b = document.querySelector("#gym .inlet").getBoundingClientRect(); return Math.hypot(a.left + a.width / 2 - b.left - b.width / 2, a.top + a.height / 2 - b.top - b.height / 2) })()`)
    if (miss > 3) p.wrong.push(`the line ends ${miss.toFixed(0)} px beside the arm`)
    if (!(await p.eval<number>(tail) > 200)) p.wrong.push("the line does not reach the mech")
    await p.click("#gym .get button")
    await p.until(`${tail} < 5`, 4000)
    await p.eval(`document.querySelector("#gym .floor").focus()`)
    await p.key("Escape")
    await p.until(`${tail} > 200`, 4000)
  }
  await p.scroll(0)
  await sleep(1500)
  // A squeeze sends a pulse down, and nobody who wants no motion sees one.
  const beat = `[...document.querySelectorAll(".x-drip .beat")].some(b => b.style.visibility === "visible")`
  await p.click(".x-hero .squeeze")
  if (p.kind === "calm") { await sleep(150); p.equal(await p.eval(beat), false, "that a pulse runs") }
  else { await p.until(beat, 1000); await p.until(`!${beat}`, 3000) }
  if (p.kind === "desktop") {
    const b = await p.busy(async () => { for (let i = 0; i < 30; i++) { await p.scroll(high * i / 30); await sleep(50) } })
    console.log(`       scrolling past everything: ${((b.script / b.fps) * 1000).toFixed(1)} ms of script a frame, ${b.fps.toFixed(0)} frames a second, the longest ${b.longest_ms.toFixed(0)} ms`)
  }
}
