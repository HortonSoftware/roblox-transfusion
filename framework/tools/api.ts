// bun framework/tools/api.ts [full.json]: writes api.txt, what the tools know of Roblox. full.json is the dump that Roblox publishes
// with every version of Studio; without it the newest one is fetched. One line for each class: what it is a kind of, then its
// properties with their types. A `*` means that a step of the simulation may write it.
import { readFileSync, writeFileSync } from "node:fs"
import { here } from "./parts"

type Member = { Name: string; MemberType: string; ValueType: { Name: string }; Security: { Read: string }; SimulationAccess?: boolean }
const newest = async () => {
  const studio = await (await fetch("https://clientsettingscdn.roblox.com/v2/client-version/WindowsStudio64")).json() as { clientVersionUpload: string }
  return (await fetch(`https://setup.rbxcdn.com/${studio.clientVersionUpload}-Full-API-Dump.json`)).text()
}
if (import.meta.main) {
  const all = (JSON.parse(Bun.argv[2] ? readFileSync(Bun.argv[2], "utf8") : await newest()).Classes as { Name: string; Superclass: string; Members: Member[] }[])
  writeFileSync(`${here}/api.txt`, all.sort((a, b) => a.Name < b.Name ? -1 : 1).map(c => `${c.Name} < ${c.Superclass}: ${c.Members.filter(m => m.MemberType === "Property" && m.Security.Read === "None").map(m => `${m.Name} ${m.ValueType.Name}${m.SimulationAccess ? "*" : ""}`).join(", ")}\n`).join(""))
}

export type Prop = { name: string; type: string; step: boolean }
/// The properties of every class, with those of the classes it is a kind of.
export function api(): Map<string, Prop[]> {
  const own = new Map<string, { of: string; props: Prop[] }>()
  for (const l of readFileSync(`${here}/api.txt`, "utf8").replace(/\r/g, "").split("\n")) { const m = /^(\S+) < (\S+): (.*)$/.exec(l); if (!m) continue
    own.set(m[1], { of: m[2], props: m[3] ? m[3].split(", ").map(p => { const at = p.lastIndexOf(" "), type = p.slice(at + 1); return { name: p.slice(0, at), type: type.replace("*", ""), step: type.endsWith("*") } }) : [] }) }
  const out = new Map<string, Prop[]>()
  for (const [name] of own) { const all: Prop[] = []; for (let c = own.get(name); c; c = own.get(c.of)) all.push(...c.props); out.set(name, all) }
  return out
}
