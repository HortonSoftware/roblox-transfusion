import type { Page } from "../look"

// What stands beside the ring for every field of the four things.
const NAMES = [
  ["Mech", "Mech.Seat", "Mech.HeadLamp.Lamp", "Mech.Engine.Motor", `Model  "Scout"`, "Health", "Boosted", "Flared", "Lit", "Swung", "Hurt"],
  ["Kaiju", "Full  300", "Health", "Spare", "Mood"], ["Door", "Door.Root.Hinge", "Leaf", "Stay"], ["Crawler", "Squashed", "Lit"],
]
const TABS = ["mech", "kaiju", "door", "crawler"], wait = (ms: number) => new Promise(ok => setTimeout(ok, ms))

export default async (p: Page) => {
  const high = () => p.eval<number>(`Math.round(document.querySelector("#thing").getBoundingClientRect().height)`)
  const ring = () => p.eval<[number, number]>(`document.querySelector(".x-thing .ring").getAttribute("transform").match(/[\\d.-]+/g).map(Number)`)
  // On the whole page the exhibit lies further down, and its clock stands still until somebody sees it.
  await p.eval(`scrollTo(0, document.querySelector("#thing").getBoundingClientRect().top + scrollY)`)
  await p.until(`document.querySelector(".x-thing .plate canvas").width > 100 && document.querySelector(".x-thing .ring").hasAttribute("transform")`)
  // The ring is open once the wire has arrived; on a phone there is no wire.
  await p.until(`document.querySelector(".x-thing .ring").getAttribute("transform").endsWith("scale(1.00)")`, 3000)
  p.equal(await p.text(".x-thing .name"), "Mech.HeadLamp.Lamp", "the name beside the first ring")
  await p.picture("", "#thing")
  const all = await high()
  for (const [t, names] of NAMES.entries()) {
    if (t) await p.click(`#thing-tab-${t}`)
    await p.until(`document.querySelectorAll(".x-thing .fields button").length === ${names.length}`)
    await wait(300)
    await p.picture(TABS[t]!, "#thing")
    for (const [i, name] of names.entries()) {
      await p.click(`#thing-field-${i}`)
      await p.until(`document.querySelector("#thing-field-${i}").getAttribute("aria-pressed") === "true"`, 2000)
      await p.says(".x-thing .name", name)
      // One stamp in the struct, on this field, and one in the function that uses it.
      p.equal(await p.eval(`[...document.querySelectorAll(".x-thing .fields mark")].map(m => m.closest("button").id).join()`), `thing-field-${i}`, `the stamp in the ${TABS[t]}`)
      p.equal(await p.eval(`document.querySelectorAll(".x-thing .use mark").length`), 1, `stamps under ${TABS[t]}.${name}`)
      p.equal(await high(), all, `the height with ${TABS[t]}.${name}`)
    }
  }
  // Whoever writes 0 for the health has a wreck: the ring falls to the floor.
  await p.click("#thing-tab-0"); await p.click("#thing-field-5"); await wait(200)
  const top = (await ring())[1]
  await p.eval(`document.querySelector(".x-thing .name input").focus()`)
  await p.send("Input.insertText", { text: "0" }); await wait(1400)
  p.equal(await p.eval(`document.querySelector(".x-thing .name input").value`), "0", "the health that was written")
  // A picture that does not move shows the 25 at once, so there the ring has less far to fall.
  p.equal((await ring())[1] > top + (p.kind === "calm" ? 50 : 150), true, "the ring at the foot of a wreck")
  await p.picture("wreck", "#thing")
  // Turning: with the word, with the keys, with the pointer.
  await p.click("#thing-field-3"); await wait(1500)
  for (const [what, act] of [["turn", () => p.click(".x-thing .act")], ["the arrow keys", async () => { await p.eval(`document.querySelector(".x-thing .grab").focus({ preventScroll: true })`); await p.key("ArrowRight") }]] as const) {
    const was = await ring(); await act(); await wait(1300)
    const now = await ring(); p.equal(Math.hypot(now[0] - was[0], now[1] - was[1]) > 4, true, `the ring after ${what}`)
  }
  if (p.kind !== "phone") {
    const was = await ring(), [x, y] = await p.spot(".x-thing .grab", 0.75, 0.5)
    for (const [type, dx] of [["mousePressed", 0], ["mouseMoved", 60], ["mouseMoved", 120], ["mouseReleased", 120]] as const) { await p.send("Input.dispatchMouseEvent", { type, x: x + dx, y, button: "left", buttons: type === "mouseReleased" ? 0 : 1, clickCount: 1 }); await wait(60) }
    const now = await ring(); p.equal(Math.hypot(now[0] - was[0], now[1] - was[1]) > 8, true, "the ring after a drag")
    await p.picture("turned", "#thing")
  }
  // The keys go round the tabs.
  await p.eval(`document.querySelector("#thing-tab-0").focus()`); await p.key("ArrowLeft")
  await p.until(`document.querySelector("#thing-tab-3").getAttribute("aria-selected") === "true"`, 2000)
  if (p.kind !== "calm") {
    await p.click("#thing-tab-0"); await p.click("#thing-field-2"); await wait(1200)
    const b = await p.busy(() => wait(2000)); console.log(`       the lamp: ${b.fps.toFixed(0)} frames a second, ${(1000 * b.script / b.fps).toFixed(1)} ms of script each, the longest ${b.longest_ms.toFixed(0)} ms`)
    await p.click("#thing-field-0"); await wait(2500)
    const still = await p.busy(() => wait(1500)); console.log(`       nothing moves: ${(1000 * still.script).toFixed(1)} ms of script a second`)
  }
}
