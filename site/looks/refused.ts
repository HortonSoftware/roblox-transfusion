import { sleep, type Page } from "../look"

// Picks every mistake, waits until all of its refusal is typed, and puts each right.
export default async (p: Page) => {
  const { refusals } = JSON.parse(await Bun.file(`${import.meta.dir}/../data/refusals.json`).text()) as { refusals: { says: string }[] }
  const says = `(document.querySelector(".x-refused .now .back .one-of > :not(.away)")?.textContent ?? "")`, rest = `document.querySelectorAll(".x-refused .now .back .rest").length`
  const high = () => p.eval<number>(`Math.round(document.querySelector("#refused").getBoundingClientRect().height)`)
  await p.until(`document.querySelectorAll(".x-refused .bad").length > 0`)
  await p.picture("", "#refused")
  const all = await high()
  for (const [i, n] of [0, 3, 8, 9, 1, 4, 5].entries()) {
    // On a phone the row of tabs is wider than the window: a finger pushes it aside first.
    if (i) { await p.eval(`document.querySelector("#refused-tab-${i}").scrollIntoView({ block: "nearest", inline: "center", behavior: "instant" })`); if (i === 1 && p.kind !== "calm") console.log(`  busy ${p.kind}: ${JSON.stringify(await p.busy(async () => { await p.click("#refused-tab-1"); await sleep(900) }))}`); else await p.click(`#refused-tab-${i}`) }
    await p.until(`${rest} === 0 && ${says} === ${JSON.stringify(refusals[n].says)}`, 6000)
    p.equal(await p.eval(`document.querySelectorAll(".x-refused .now .one-of > :not(.away) .bad").length > 0`), true, `a red line in tab ${i}`)
    p.equal(await high(), all, `the height of tab ${i}`)
    await p.picture(`${i}`, "#refused")
    await p.click(".x-refused .now .cure .stamp")
    await p.until(`${says} === "no message. it is right now."`, 3000)
    p.equal(await p.eval(`document.querySelectorAll(".x-refused .now .one-of > :not(.away) .bad").length`), 0, `red lines after the cure in tab ${i}`)
    p.equal(await high(), all, `the height of tab ${i}, put right`)
    if (i === 1) await p.picture("right", "#refused")
  }
}
