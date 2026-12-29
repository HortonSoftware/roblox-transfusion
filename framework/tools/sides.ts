// Writes `rows.luau`: for each kind of thing of a game the few functions that go straight from its fields to its instance. In
// every step they look at every value, so they are written out for each type instead of asking a list of keys.
import { api } from "./api"
import type { Key, Kind } from "./build"

const TYPES: Record<string, string> = { Flag: "boolean", Num: "number", Text: "string" }
/// Whether the value of this key stands in the blank row as it stands on the instance. A list of players does not.
const straight = (row: unknown, k: Key) => {
  const at = k.field.split(".").reduce((x, f) => (x as Record<string, unknown> | undefined)?.[f], row)
  return k.zero.tag === "Spot" ? !!(at as { vector?: number[] })?.vector : typeof at === TYPES[k.zero.tag]
}

export function sides(kinds: Kind[]): string {
  const props = api(), out: string[] = []
  for (const kind of kinds) {
    const keys = kind.keys, player = kind.tag === "Player", at = keys.findIndex(k => k.name === ":Position") + 1, body = at ? keys[at - 1].field.split(".")[0] : ""
    const seats = keys.flatMap((k, i) => k.name.endsWith(":Occupant") ? [i + 1] : []), store: string[] = [], now: number[] = []
    const mine = keys.flatMap((k, i) => (at && i + 1 >= at && i + 1 <= at + 3) || k.name === ":UserId" ? [] : [[k, i + 1] as const])
    for (const [k, i] of mine) {
      const [, child, prop] = /^(.*?):(.+)$/.exec(k.name) ?? [], number = k.zero.tag === "Num" || k.zero.tag === "Spot" ? " and v == v" : ""
      const step = !!child && !seats.includes(i) && !!props.get(k.class)?.find(p => p.name === prop)?.step
      if (step) now.push(i)
      const write = k.long || step ? `row.kind.access[${i}].write(row, v, ${i})` : child ? `side:wait(row, ${i}, v)`
        : player && k.saved === 0 ? `if on then on:SetAttribute("${k.name}", v) end` : `row.inst:SetAttribute("${k.name}", v)`
      // what a player keeps stands on the Player, which never goes back after a wrong guess: only the server writes it
      store.push(`\t\tv = it.${k.field}\n\t\tif v ~= raw[${i}]${number}${k.saved ? " and side.server" : ""} then raw[${i}] = v; side.writes += 1; ${write} end`)
    }
    const plain = mine.every(([k]) => straight(kind.row, k))
    const seat = (i: number) => { const f = keys[i - 1].field, [, who, user] = /^(.*)\.(\w+)$/.exec(f)!; return `{ k = ${i}, get = function(it: any): number return it.${f} end, set = function(it: any, user: number) it.${who} = { ${user} = user } end }` }
    out.push(`rows.${kind.tag} = {
\tat = ${at}, here = ${at ? at + 3 : 0}, body = "${body}", seats = { ${seats.map(seat).join(", ")} }, now = { ${now.map(i => `[${i}] = true`).join(", ")} } :: { [number]: boolean },
${plain ? `\tstore = function(it: any, row: any, side: any)\n\t\tlocal raw${player ? ", on" : ""}, v: any = row.raw${player ? ", row.on" : ""}, nil\n${store.join("\n")}\n\tend,\n` : ""}}\n`)
  }
  return `--!strict\n--!optimize 2\n-- Written by the build from the types of this game: how each kind of thing gets from its fields to its instance.\nlocal rows: { [string]: any } = {}\n\n${out.join("\n")}\nreturn rows\n`
}
