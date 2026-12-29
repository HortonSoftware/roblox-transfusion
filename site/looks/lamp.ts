import type { Page } from "../look"

// Switches the lamp, is told no, ticks `Lit`, goes on another server, and reads after each what the two see and what is stored.
export default async (p: Page) => {
  const says = `[...document.querySelectorAll(".x-lamp .screens strong")].map(s => s.textContent).join(" ")`
  const dark = `document.querySelector(".x-lamp .tick").getAttribute("aria-checked") === "false"`
  const lit = `[...document.querySelectorAll(".x-lamp .ln.on")].map(l => l.textContent.trim()).join(" | ")`
  await p.until(`document.querySelector(".x-lamp .night canvas").width > 100`)
  await p.until(`${says} === "0 0 nothing Lit" && ${dark}`)
  await p.picture("", "#lamp")
  // The press: both see it, one count goes up. Again at once: the game's own words for no.
  await p.click(".x-lamp .prompt button")
  await p.until(`${says} === "1 0 nothing Lit" && !(${dark})`)
  await p.click(".x-lamp .prompt button")
  await p.says(".x-lamp .prompt button", "Ready in 1")
  await p.until(`${lit} === "lamp.switched.again(step, 0.5)?"`)
  p.equal(await p.eval(says), "1 0 nothing Lit", "after a press too soon, what stands on the screens")
  await p.picture("no", "#lamp")
  // Typed into Properties: the lamp follows, and no count.
  await p.until(`document.querySelector(".x-lamp .prompt button").innerText === "SWITCH"`)
  await p.click(".x-lamp .tick")
  await p.until(`${says} === "1 0 nothing Lit" && ${dark} && ${lit} === "lamp.bulb.enabled = lamp.lit"`)
  await p.click(".x-lamp .tick")
  await p.until(`${says} === "1 0 nothing Lit" && !(${dark})`)
  // A walk around the lamp, by keyboard and by hand, and one more press from there.
  const you = `document.querySelector(".x-lamp .you").style.translate`, stood = await p.eval<string>(you)
  await p.eval(`document.querySelector(".x-lamp .floor").focus()`)
  await p.key("Enter")
  await p.until(`${you} !== ${JSON.stringify(stood)}`)
  await p.click(".x-lamp .floor", 0.4, 0.86)
  await Bun.sleep(1100)
  await p.picture("walked", "#lamp")
  await p.click(".x-lamp .prompt button")
  await p.until(`${says} === "2 0 nothing Lit" && ${dark}`)
  await Bun.sleep(700)
  await p.click(".x-lamp .prompt button")
  await p.until(`${says} === "3 0 nothing Lit" && !(${dark})`)
  // Ben presses: the lamp follows him too, and only his count moves.
  await Bun.sleep(700)
  await p.click(".x-lamp .acts .act")
  await p.until(`${says} === "3 1 nothing Lit" && ${dark}`)
  await p.says(".x-lamp .result", "Ben pressed")
  await Bun.sleep(700)
  await p.click(".x-lamp .prompt button")
  await p.until(`${says} === "4 1 nothing Lit" && !(${dark})`)
  // Another server: dark again, and the count is there again.
  await p.click(".x-lamp .acts .act:last-child")
  await p.until(`${says}.endsWith("4 Lit")`)
  await p.until(`${says} === "4 1 4 Lit" && ${dark} && !document.querySelector(".x-lamp .prompt button").disabled`, 12000)
  await p.says(".x-lamp .result", "another server")
  await p.picture("next", "#lamp")
  if (p.kind !== "calm") {
    await p.click(".x-lamp .prompt button")
    const b = await p.busy(() => Bun.sleep(3000))
    console.log(`       ${p.kind}: ${b.fps.toFixed(0)} pictures a second, ${(b.script / b.fps * 1000).toFixed(2)} ms of script each, the longest ${b.longest_ms.toFixed(0)} ms`)
  }
}
