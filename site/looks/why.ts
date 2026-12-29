import { sleep, type Page } from "../look"

// Walks the story back to Ada's press, plays it forward again, picks every line, and holds the replay against the printed story.
export default async (p: Page) => {
  const story = JSON.parse(await Bun.file(`${import.meta.dir}/../data/story.json`).text()).lines as { at: number; text: string }[]
  const on = `[...document.querySelectorAll(".x-why .link")].findIndex(l => l.classList.contains("on"))`
  const high = () => p.eval<number>(`Math.round(document.querySelector("#why").getBoundingClientRect().height)`)
  await p.until(`document.querySelectorAll(".x-why .link").length === 6`)
  p.equal(await p.eval(`document.querySelector(".x-why .scene").dataset.seconds`), [4, 3, 2, 0].map(i => story[i].at.toFixed(2)).join(" "), "when it happens in the replay and in the story")
  p.equal(await p.eval(`[...document.querySelectorAll(".x-why .link")].map(l => l.textContent).join("|")`), story.map(l => l.text).join("|"), "the words of the story")
  await sleep(600)
  await p.picture("", "#why")
  const all = await high()
  for (const i of [1, 2, 3, 4]) {
    await p.click(".x-why .next .stamp")
    await p.until(`${on} === ${i}`)
    await sleep(p.kind === "calm" ? 200 : 1700)
    p.equal(await high(), all, `the height at line ${i}`)
    await p.picture(`${i}`, "#why")
  }
  if (p.kind !== "calm") console.log(`  busy ${p.kind}: ${JSON.stringify(await p.busy(async () => { await p.click(".x-why .next .stamp"); await sleep(2800) }))}`)
  else await p.click(".x-why .next .stamp")
  await p.until(`${on} === 0`, 9000)
  await sleep(p.kind === "calm" ? 200 : 1600)
  await p.picture("played", "#why")
  await p.click(".x-why .link:last-child")
  await p.until(`${on} === 5`)
  await sleep(p.kind === "calm" ? 200 : 1500)
  await p.picture("5", "#why")
  await p.click("#why-tab-1")
  await sleep(p.kind === "calm" ? 200 : 1500)
  p.equal(await high(), all, "the height of the other tab")
  await p.picture("versions", "#why")
  // On a phone the picture stays in sight while one walks down the story and the code.
  if (p.kind === "phone") {
    await p.click("#why-tab-0")
    await p.eval(`document.querySelector(".x-why .next").scrollIntoView({ block: "center", behavior: "instant" })`)
    p.equal(await p.eval(`Math.round(document.querySelector(".x-why .scene").getBoundingClientRect().top)`), 0, "where the picture stands above the code")
  }
}
