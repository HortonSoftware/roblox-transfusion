import type { Page } from "../look"

// Every statement is lit once from either side. data/luau.json says which line of Blood each line of Luau came from; where it names the arm
// before (every elseif of \`hunt\`), and where it names one line of a statement of two, the page may differ, and only there.
const wait = (ms: number) => new Promise(ok => setTimeout(ok, ms))

export default async (p: Page) => {
  const data = JSON.parse(await Bun.file(`${import.meta.dir}/../data/luau.json`).text()) as Record<string, [number, string, string][]>
  const high = () => p.eval<number>(`Math.round(document.querySelector("#luau").getBoundingClientRect().height)`)
  const lit = (side: string) => p.eval<string[]>(`[...document.querySelectorAll(".x-luau .now .${side} .ln.on")].map(l => l.textContent.trim())`)
  await p.until(`(document.querySelector(".x-luau .now .thread path").getAttribute("d") ?? "").length > 20`)
  await p.picture("", "#luau")
  const all = await high(), names = ["buy", "boost", "hunt"], from = { buy: [data.buy!], boost: [data.boost!, data.drive!], hunt: [data.hunt!] } as Record<string, [number, string, string][][]>
  for (const [t, name] of names.entries()) {
    if (t) await p.click(`#luau-tab-${t}`)
    await p.until(`document.querySelector("#luau-tab-${t}").getAttribute("aria-selected") === "true"`, 2000)
    const files: Record<string, string[]> = {}
    const blood = async (at: string) => { const [f, n] = at.split(":"); files[f!] ??= (await Bun.file(`${import.meta.dir}/../../games/gym/${f}`).text()).split(/\r?\n/); return files[f!]![+n! - 1]!.trim() }
    const many = await p.eval<number>(`document.querySelectorAll(".x-luau .now .blood .pair").length`)
    p.equal(await p.eval(`document.querySelectorAll(".x-luau .now .luau .pair").length`), many, `statements of ${name} on both sides`)
    for (let i = 0; i < many; i++) {
      await p.eval(`document.querySelectorAll(".x-luau .now .${i % 2 ? "luau" : "blood"} .pair")[${i}].click()`); await wait(30)
      const [b, l] = [await lit("blood"), await lit("luau")]
      p.equal(b.length > 0 && l.length > 0, true, `something lit on both sides of ${name} ${i}`)
      for (const row of l) {
        const r = from[name]!.flat().filter(x => x[2].trim() === row)
        if (!r.length) { p.wrong.push(`${name}: "${row}" is not in luau.json`); continue }
        const came = await Promise.all(r.map(x => blood(x[1])))
        if (!came.some(c => b.includes(c)) && !/^(elseif|else$|end|--- |local function|function own)/.test(row)) p.wrong.push(`${name}: "${row}" came from "${came[0]}", but "${b.join(" / ")}" is lit`)
      }
    }
    p.equal(await high(), all, `the height of ${name}`)
    await p.eval(`document.querySelectorAll(".x-luau .now .blood .pair")[${[5, 2, 6][t]}].click()`); await wait(250)
    await p.picture(name, "#luau")
  }
  // "next line" goes on, and round at the end.
  await p.click("#luau-tab-0"); await wait(100)
  const seen = new Set<string>(); for (let i = 0; i < 9; i++) { await p.click(".x-luau .act"); await wait(60); seen.add((await lit("blood")).join()) }
  p.equal(seen.size, 9, "the statements that \"next line\" lights")
  if (p.kind === "desktop") {
    await p.move(".x-luau .now .luau .pair:nth-of-type(5)"); await wait(80)
    p.equal((await lit("blood"))[0]?.startsWith("if by.kept.owns.has(item)"), true, "the Blood of the line that one points at")
    const b = await p.busy(async () => { for (let i = 1; i <= 9; i++) { await p.move(`.x-luau .now .luau .pair:nth-of-type(${i})`); await wait(40) } })
    console.log(`       nine lines pointed at: ${(1000 * b.script / b.fps).toFixed(1)} ms of script a frame, the longest ${b.longest_ms.toFixed(0)} ms`)
  }
}
