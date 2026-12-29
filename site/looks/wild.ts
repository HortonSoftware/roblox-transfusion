import { sleep, type Page } from "../look"

// Plays half a minute to its end, faster, and holds it against the run that the test runner printed; other dice; the test with a cheat.
// Whoever wants nothing to move gets each end at once.
export default async (p: Page) => {
  const run = JSON.parse(await Bun.file(`${import.meta.dir}/../data/wild.json`).text()) as { changes: number; said: [number, string][] }
  const strong = (i: number) => `document.querySelectorAll(".x-wild .counter strong")[${i}].textContent`, told = `[...document.querySelectorAll(".x-wild .log li")].map(l => l.innerText.replace(/\\s+/g, " ").trim())`
  const high = () => p.eval<number>(`Math.round(document.querySelector("#wild").getBoundingClientRect().height)`)
  const recorded = async () => {
    p.equal(await p.eval(strong(2)), run.changes.toLocaleString("en-US"), "changes in this run and in the recording")
    p.equal(await p.eval(strong(3)), "checked 600 times", "the law")
    // The recording names less: every line of it has to be there. It counts its steps from 0; the page counts them as the story of a failed test does.
    const lines = await p.eval<string[]>(told), last = run.said.map(([at, says]) => `${(at + 0.05).toFixed(2)}${says}`).reverse().slice(0, 6)
    for (const l of last) if (!lines.some(x => x.replace(" ", "") === l.replace(" ", ""))) p.equal(lines, l, "what happened last")
  }
  await p.until(`document.querySelectorAll(".x-wild .log li").length > 3`)
  await sleep(500)
  await p.picture("", "#wild")
  const all = await high()
  await p.click(".x-wild .keys .stamp")
  if (p.kind === "calm") {
    await p.until(`${strong(0)} === "30.00"`)
    await p.picture("end", "#wild")
    await recorded()
    const t = performance.now()
    await p.click(".x-wild .keys .act"); await p.until(`${strong(1)} === "0" && ${strong(0)} === "30.00"`); console.log(`  600 steps at once: ${Math.round(performance.now() - t)} ms`)
  } else {
    await sleep(2300)
    await p.picture("playing", "#wild")
    console.log(`  busy ${p.kind}: ${JSON.stringify(await p.busy(async () => { await sleep(3000) }))}`)
    await p.eval(`document.querySelector(".x-wild .hold").focus()`)
    const up = await p.down("Enter")
    await sleep(900)
    console.log(`  busy ${p.kind}, faster: ${JSON.stringify(await p.busy(async () => { await sleep(1200) }))}`)
    await p.until(`${strong(0)} === "30.00"`, 20000)
    await up()
    await recorded()
    p.equal(await high(), all, "the height at the end")
    await sleep(1600)
    await p.picture("end", "#wild")
    await p.click(".x-wild .keys .act")
    await p.until(`${strong(1)} === "0"`)
    await sleep(4000)
  }
  await p.click("#wild-tab-1")
  await p.until(`${strong(1)} === "7" && document.querySelector(".x-wild #wild-2").textContent === "Eve"`)
  p.equal(await high(), all, "the height of the other tab")
  console.log(`  ${await p.eval(strong(2))}`)
  await p.click(".x-wild .keys .stamp")
  if (p.kind === "calm") { await p.until(`${strong(0)} === "20.00"`); p.equal(await p.eval(strong(3)), "checked 400 times", "the law with a cheat") }
  else await sleep(4500)
  await p.picture("cheat", "#wild")
  if (!/^\d\d+ times$/.test(await p.eval<string>(strong(2)))) p.equal(await p.eval(strong(2)), "many times", "how often the cheat asked")
}
