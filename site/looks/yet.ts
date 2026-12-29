import type { Page } from "../look"

// The pictures are there, small enough, and in their own colours only when somebody points at them.
export default async (p: Page) => {
  const img = (n: number) => `document.querySelectorAll(".x-yet .seen img")[${n}]`
  p.equal(await p.eval(`document.querySelectorAll(".x-yet .seen img").length`), 6, "how many pictures there are")
  for (let n = 0; n < 6; n++) {
    await p.eval(`${img(n)}.scrollIntoView({ block: "center", behavior: "instant" })`)
    await p.until(`${img(n)}.complete && ${img(n)}.naturalWidth === 1200 && ${img(n)}.naturalHeight === 568`)
  }
  const ink = `getComputedStyle(${img(0)}).filter`
  if (p.kind === "phone") p.equal(await p.eval(ink), "grayscale(1) brightness(0.85) contrast(1.15)", "the ink of a picture on a phone")
  else {
    p.equal((await p.eval<string>(ink)).startsWith("grayscale(1)"), true, "a picture at rest is grey")
    await p.picture("", "#yet")
    await p.move(".x-yet .seen figure:nth-child(1) a")
    await p.until(`${ink} === "none"`)
    await p.move(".x-yet .nots")
    await p.until(`${ink} !== "none"`)
    await p.eval(`document.querySelectorAll(".x-yet .seen a")[2].focus({ focusVisible: true })`)
    await p.until(`getComputedStyle(${img(2)}).filter === "none"`)
  }
  await p.picture(p.kind === "phone" ? "" : "pointed", "#yet")
}
