import type { Page } from "../look"

const kept = (of: string) => `[...document.querySelectorAll(".${of}-it .kept strong")].map(s => s.textContent).join(" | ")`
const time = (of: string) => `Number(document.querySelector(".${of}-it .moment .n").textContent.replace("Time=", ""))`
const shown = (of: string) => `!document.querySelector(".${of}-it").classList.contains("away") && getComputedStyle(document.querySelector(".${of}-it .track")).visibility === "visible"`

/** Types the other number into the file that plays, sends it, and sees that the other file has the same game a step later. */
export async function sends(p: Page, from: string, to: string, fast: number) {
  await p.click(`.${from}-it .number`)
  await p.says(`.${from}-it .number`, `${fast}.0`)
  const before = await p.eval<number>(time(from))
  await p.click(`.${from}-it .send`)
  await p.until(`${kept(to)} === "${fast} studs a second | Ada | 500 | Fight"`)
  await p.until(`${shown(to)} && !(${shown(from)})`)
  const after = await p.eval<number>(time(to))
  if (!(after >= before && after < before + 3)) p.wrong.push(`the clock of the game went from ${before} to ${after}`)
}

// The other number is typed and sent, and the other file goes on with the same game at twice the speed.
export default async (p: Page) => {
  await p.until(`document.querySelector(".fresh-it .track canvas").width > 100`)
  await p.until(`${kept("fresh")} === "24 studs a second | Ada | 500 | Fight" && ${shown("fresh")} && !(${shown("newer")})`)
  await p.picture("", "#fresh")
  if (p.kind !== "calm") {
    const b = await p.busy(() => Bun.sleep(3000))
    console.log(`       ${p.kind}: ${b.fps.toFixed(0)} pictures a second, ${(b.script / b.fps * 1000).toFixed(2)} ms of script each, the longest ${b.longest_ms.toFixed(0)} ms`)
  }
  await sends(p, "fresh", "newer", 48)
  await Bun.sleep(700)
  await p.picture("sent", "#fresh")
}
