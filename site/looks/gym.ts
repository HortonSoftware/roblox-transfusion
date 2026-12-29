// Plays through the end of the page: the filling, getting in, driving, the answers of the keys, and out again.
import type { Page } from "../look"

const GET = "#gym .get button", FLOOR = "#gym .floor", STATE = "#gym .state", ANSWER = "#gym .answer"
const line = "([...document.querySelectorAll('#gym .say .one-of > *')].find(x => getComputedStyle(x).visibility !== 'hidden')?.textContent ?? '')"
const wait = (ms: number) => new Promise(done => setTimeout(done, ms))

export default async function (p: Page) {
  const phone = p.kind === "phone", calm = p.kind === "calm"

  // First the blood has come only so far. On a page with this band alone nobody broadcasts, and it goes by how far one has read.
  const alone = await p.eval<boolean>(`!document.querySelector("#hero")`)
  if (alone) await p.until(`${line}.includes("of the blood is in")`)
  await p.eval(`document.body.style.paddingBottom = "1800px"`)
  await wait(1700)
  await p.scroll(alone ? 30 : await p.eval<number>(`document.querySelector("#gym").getBoundingClientRect().top + scrollY - innerHeight * ${phone ? 0 : 0.25}`))
  await wait(1600)
  const part = await p.eval(`parseInt(${line})`)
  if (!(part > 5 && part < 95)) p.wrong.push(`the line above says ${part}% while the page goes on below`)
  if (await p.eval(`document.querySelector("${GET}").disabled`)) p.wrong.push("get in cannot be pressed while it fills")
  await p.picture("fills")
  const inlet = await p.eval(`(() => { const a = document.querySelector("#gym .inlet").getBoundingClientRect(), b = document.querySelector("#gym .stage").getBoundingClientRect(); return { x: (a.x - b.x) / b.width, y: (a.y - b.y) / b.height } })()`)
  if (!(inlet.x > 0.1 && inlet.x < 0.9 && inlet.y > 0.2 && inlet.y < 0.8)) p.wrong.push(`the inlet stands at ${JSON.stringify(inlet)}`)

  // All of it. Whoever wants no motion gets in before that here: the rest runs in at once.
  if (!calm) {
    await p.eval(`document.body.style.paddingBottom = ""`)
    await p.eval(`window.scrollTo(0, document.documentElement.scrollHeight)`)
    await p.until(`${line}.includes("all of it is in.")`)
    await p.eval(`document.querySelector("#gym").scrollIntoView({ block: "start" })`)
    await wait(2200)
    await p.picture("full")
  }
  if (!calm) await busy(p, "the mech is full", () => wait(1000))

  // In.
  await p.click(GET)
  await p.until(`document.querySelector("#gym").classList.contains("plays")`)
  await wait(calm ? 300 : 700)
  if (!calm) await p.picture("swing")
  await wait(1300)
  p.equal(await p.eval(`document.activeElement === document.querySelector("${FLOOR}")`), true, "the picture has the focus after get in")
  await p.says(STATE, "300 / 300")
  await p.picture("plays")
  if (phone) return await thumbs(p)

  // It drives, and nothing else moves.
  const top = await p.eval("scrollY")
  const w = await p.down("w")
  await wait(900)
  await p.key("q")
  await wait(120)
  await p.key("q")
  await p.until(`document.querySelector("${ANSWER}").textContent.startsWith("Ready in")`)
  await p.picture("boosts")
  await w()
  await p.key("ArrowDown")
  p.equal(await p.eval("scrollY"), top, "an arrow does not scroll while one plays")
  await p.key("f")
  await wait(500)
  await p.key("r")
  await wait(60)
  await p.picture("flare")

  // Out of it on foot, and in again.
  await p.key("e")
  await p.until(`${line}.includes("on foot")`)
  await wait(900)
  await p.picture("foot")
  await p.until(`!document.querySelector("#gym .near").hidden`)
  await p.key("e")
  await p.until(`!${line}.includes("on foot")`)
  await p.key("g")
  await p.until(`document.querySelector("#gym .server").textContent.includes("hide the server")`)
  const d = await p.down("d")
  await wait(1000)
  await p.picture("server")
  // The focus goes while a key is down: it must not stay down.
  await p.eval(`document.activeElement.blur()`)
  await wait(500)
  await d()
  await p.eval(`document.querySelector("${FLOOR}").focus({ preventScroll: true })`)
  await p.key("g")
  await p.until(`document.querySelector("#gym .server").textContent.includes("show the server")`)

  if (!calm) {
    await busy(p, "driving", async () => { const up = await p.down("w"); await wait(1500); await up() })
  }
  await p.picture("later")

  // And the page has its arrows back.
  await p.key("Escape")
  await p.until(`document.querySelector("#gym").classList.contains("waits")`)
  await wait(1900)
  const before = await p.eval("scrollY")
  await p.key("ArrowUp")
  await wait(400)
  if (await p.eval("scrollY") >= before) p.wrong.push("an arrow does not scroll the page after Escape")
  await p.picture("out")
}

async function busy(p: Page, when: string, what: () => Promise<unknown>) {
  const much = await p.busy(async () => { await what() })
  console.log(`       ${p.kind}, ${when}: ${(much.script / much.fps * 1000).toFixed(1)} ms of script a frame, ${much.fps.toFixed(0)} frames a second, the longest ${much.longest_ms.toFixed(0)} ms`)
}

async function thumbs(p: Page) {
  await busy(p, "playing", () => wait(1500))
  await p.click("#gym .stick", 0.9, 0.2)
  await p.click("#gym .pad-0")
  await wait(150)
  await p.click("#gym .pad-0")
  await p.until(`document.querySelector("${ANSWER}").textContent.startsWith("Ready in")`)
  await p.click("#gym .pad-1")
  await wait(60)
  await p.picture("pads")
  await p.click("#gym .leave")
  await p.until(`document.querySelector("#gym").classList.contains("waits")`)
}
