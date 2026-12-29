// Code of this repo that the page shows. samples/NAME.json belongs to the band NAME and says what to cut out of which file:
//   { "buy": { "file": "games/gym/shop.blood", "from": "/// Buys it", "to": "}" } }
// becomes the text SHOP_BUY in Blood. It begins at the first line that begins with `from`, and ends with the first line after it that
// begins with `to`. A list instead of one cut is put together, with an empty line between. When a line is gone the build stops, so that
// the page and the code cannot drift apart.
import { existsSync, readdirSync, readFileSync } from "node:fs"
import { Stop } from "../compiler/tools"

interface Cut { file: string; from: string; to: string }
export interface Sample { file: string; line: number; text: string }

/** Only what belongs to the bands `of`, so that somebody else's half-written sample does not stop a build. */
export function samples(repo: string, of: string[]): Record<string, Sample> {
  const dir = `${repo}/site/samples`, out: Record<string, Sample> = {}
  for (const f of existsSync(dir) ? readdirSync(dir).filter(f => f.endsWith(".json") && of.includes(f.slice(0, -5))).sort() : []) {
    const band = f.slice(0, -5)
    for (const [name, wanted] of Object.entries(JSON.parse(readFileSync(`${dir}/${f}`, "utf8")) as Record<string, Cut | Cut[]>)) {
      const cuts = Array.isArray(wanted) ? wanted : [wanted], texts: string[] = []
      let first = 0
      for (const c of cuts) {
        const lines = readFileSync(`${repo}/${c.file}`, "utf8").replace(/\r/g, "").split("\n")
        const a = lines.findIndex(l => l.startsWith(c.from)), b = a < 0 ? -1 : lines.findIndex((l, i) => i >= a && l.startsWith(c.to) && (i > a || c.to === c.from))
        if (a < 0 || b < 0) throw new Stop(`site/samples/${f}, ${name}: ${c.file} has no line that begins with ${JSON.stringify(a < 0 ? c.from : c.to)}${a < 0 ? "" : " after it"}`)
        first ||= a + 1
        const text = lines.slice(a, b + 1), dent = Math.min(...text.filter(l => l.trim()).map(l => l.length - l.trimStart().length))
        texts.push(text.map(l => l.slice(dent)).join("\n"))
      }
      out[`${band}_${name}`] = { file: cuts[0].file, line: first, text: texts.join("\n\n") }
    }
  }
  return out
}
