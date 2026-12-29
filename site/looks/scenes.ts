import type { Page } from "../look"
import { sleep } from "../look"

const HERE = ".x-scenes .tale .here", ADA = ".x-scenes .ada", BEN = ".x-scenes .ben", LOG = ".x-scenes .log"

export default async (p: Page) => {
  const key = (who: string, label: string) => p.eval<string>(`(() => { const i = [...document.querySelectorAll("${who} .key")].findIndex(k => k.textContent === "${label}"); return i < 0 ? "" : "${who} .key:nth-child(" + (i + 1) + ")" })()`)
  const press = async (who: string, label: string) => { await p.until(`[...document.querySelectorAll("${who} .key")].some(k => k.textContent === "${label}")`); await p.click(await key(who, label)) }
  const line = async (part: string) => p.click(`.x-scenes .tale .row:nth-child(${await p.eval(`[...document.querySelectorAll(".x-scenes .tale .row")].findIndex(r => r.textContent.includes(${JSON.stringify(part)})) + 1`)}) .line`)
  // From its beginning, so that nothing of the page's own corner lies over it.
  const top = async () => { await p.eval(`document.querySelector("#scenes").scrollIntoView({ block: "start", behavior: "instant" })`); await p.click(".x-scenes .top .act") }
  const height = () => p.eval<number>(`document.querySelector("#scenes").offsetHeight`)
  /** When a line of the scene's own log is from, on the game's clock. */
  const when = (part: string) => p.eval<number>(`+([...document.querySelectorAll("${LOG} .row")].find(r => r.textContent.includes(${JSON.stringify(part)}))?.querySelector(".at").textContent ?? -1)`)

  await p.until(`document.querySelector(".x-scenes .two canvas").width > 100`)
  await sleep(400)
  await p.picture("", "#scenes")
  const high = await height()
  await p.says(HERE, "somebody begins it")

  // What stands lit, one line after the other, and with what on both screens. The page writes it down itself, so that nothing is missed
  // while this PC is busy. content.md, exhibit 5, has the same table from the framework's own stand-in.
  await p.eval(`(() => { window.__went = []
    const text = who => document.querySelector(who + " .said").innerText.replace(/\\s+/g, " ").trim(), film = who => document.querySelector(who).className.includes("film")
    const see = () => { const now = { line: document.querySelector("${HERE}")?.textContent.trim() ?? "", words: [text("${ADA}"), text("${BEN}")], film: [film("${ADA}"), film("${BEN}")] }, last = __went.at(-1); if (last?.line === now.line) Object.assign(last, now); else __went.push(now) }
    new MutationObserver(see).observe(document.querySelector("#scenes"), { subtree: true, childList: true, characterData: true, attributes: true }); see() })()`)
  const came = (part: string, ms = 9000) => p.until(`__went.some(w => w.line.includes(${JSON.stringify(part)}))`, ms)
  await press(ADA, "begin")
  await came("Pilots, this is your hangar.")
  p.equal(await height(), high, "the height in the film")
  const begun = await when("somebody begins it")
  if (p.kind === "calm") { await p.picture("hall", "#scenes"); await press(ADA, "skip") }
  await came("s.choose(")
  if (p.kind !== "calm") {
    const [hangar, practice] = [await when("Pilots, this") - begun, await when("That one is") - begun]
    if (Math.abs(hangar - 3.5) > 0.1 || Math.abs(practice - 7) > 0.15) p.wrong.push(`the words of the film are over after ${hangar} and ${practice} seconds, not 3.5 and 7`)
  }
  await press(ADA, "docks")
  await p.until(`document.querySelector("${ADA} .stamp")?.textContent === "docks"`)
  await p.picture("ask", "#scenes")
  await press(BEN, "bridge")
  await came(".Bridge")
  await p.until(`document.querySelector("${ADA} .said").innerText.startsWith("The bridge")`)
  p.equal(await height(), high, "the height at the answer")
  await p.picture("answer", "#scenes")
  if (p.kind !== "calm") {
    await p.until(`__went.at(-1).line.includes("somebody begins it") && __went.at(-1).words[0] === ""`)
    const both = (t: string) => [t, t], hers = [true, false], nobody = [false, false]
    // Ada was for the docks and Ben for the bridge: a draw is the first of the list.
    p.equal((await p.eval<{ line: string; words: string[]; film: boolean[] }[]>("__went")).map(w => [w.line.match(/"([^"]*)"/)?.[1] ?? "", w.words, w.film]), [
      ["somebody begins it", both(""), nobody],
      ["Pilots, this is your hangar.", both("Pilots, this is your hangar."), hers],
      ["That one is for practice. Tonight a bigger one comes.", both("That one is for practice. Tonight a bigger one comes."), hers],
      ["Bridge or docks? Where do we stand?", both("Bridge or docks? Where do we stand?"), nobody],
      ["The bridge, then. It has to come past us.", both("The bridge, then. It has to come past us."), nobody],
      ["somebody begins it", both(""), nobody],
    ], "the line it waits at, the words on both screens, and who sees a shot")
    await line("Pilots")
    await sleep(900)
    await p.picture("hall", "#scenes")
    await line("That one")
    await sleep(900)
    await p.picture("eye", "#scenes")
  }

  // Ben comes to the desk: now the film is for both, and goes on when both want to.
  await top()
  await p.says(HERE, "Pilots")
  await line("s.until(")
  await p.says(HERE, "somebody begins it")
  await press(BEN, "to the desk")
  if (p.kind !== "calm") {
    await sleep(3600)
    await p.picture("near", "#scenes")
    await press(ADA, "begin")
    await p.until(`document.querySelector("${ADA}").className.includes("film") && document.querySelector("${BEN}").className.includes("film")`)
    await sleep(500)
    await press(ADA, "skip")
    await p.says(`${ADA} .keys`, "Waiting for the others")
    await p.picture("both", "#scenes")
    await press(BEN, "skip")
    await p.says(HERE, "s.choose(")
  }

  // A press on a line plays on to it, or begins again.
  for (const [part, words] of [[".Docks", "The docks, then. There is room to fight."], ["That one", "That one is for practice. Tonight a bigger one comes."], ["s.choose(", "Bridge or docks? Where do we stand?"], [".Bridge", "The bridge, then. It has to come past us."], ["Pilots", "Pilots, this is your hangar."]]) {
    await line(part)
    await p.says(HERE, part)
    await p.until(`document.querySelector("${ADA} .said").innerText.replace(/\\s+/g, " ") === ${JSON.stringify(words)}`)
  }

  // New code in the middle of a line: the scene knows the same, letter for letter.
  await p.eval(`document.querySelector("#scenes-tab-0").focus()`)
  await p.key("ArrowRight")
  await sleep(300)
  const log = () => p.eval<string>(`document.querySelector("${LOG}").textContent`)
  const before = await log()
  await top()
  await p.says(".x-scenes .result", "at the same line")
  p.equal(await log(), before, "what the scene knows after new code")
  p.equal(await height(), high, "the height in what it knows")
  if (p.kind !== "calm") await p.until(`document.querySelector("${LOG} .here").textContent.includes("Bridge or docks?")`, 9000)
  await p.picture("knows", "#scenes")
  if (p.kind === "calm") return
  await p.click("#scenes-tab-0")
  await top()
  const b = await p.busy(() => sleep(3000))
  console.log(`       ${b.fps.toFixed(0)} pictures a second, ${(b.script * 1000 / b.fps).toFixed(1)} ms of script in each, the longest ${b.longest_ms.toFixed(0)} ms`)
}
