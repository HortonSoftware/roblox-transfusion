// The place as gate and Studio take it. What stands in ReplicatedStorage and StarterGui becomes one model file for each
// instance directly below the service: the one that somebody made, games/GAME/models/NAME.model.json, or a plain one from the
// place's text. Of the Workspace there is only a plain one to try the game in, as a script for Studio's Edit mode; the real
// one is world units, and no code stands on the same path.
import { existsSync, readFileSync } from "node:fs"
import { api } from "./api"
import { here, read } from "./parts"

type Val = { tag: string; value?: unknown }
export type Node = { path: string; name: string; class: string; tags: string[]; at: { vector: number[] }; vals: [string, Val][] }
type Model = { name?: string; className: string; properties?: Record<string, unknown>; attributes?: Record<string, unknown>; children?: Model[] }

const plain = (v: Val) => (v.value as { vector?: number[] })?.vector ?? v.value
const below = (nodes: Node[], path: string) => nodes.filter(n => n.path.startsWith(`${path}.`) && !n.path.slice(path.length + 1).includes("."))

/// How a plain one looks: nothing pretty, but everything can be read and pressed.
function look(n: Node, parent: Node | undefined, i: number): Record<string, unknown> {
  const text = { TextScaled: true, TextWrapped: true, BackgroundTransparency: 0.3, BackgroundColor3: [0.1, 0.1, 0.12], TextColor3: [1, 1, 1] }
  const on_screen = parent?.class === "ScreenGui", at = [[0, 20], [0, 60 + i * 34]], size = [[0, 260], [0, 30]]
  switch (n.class) {
    case "ScreenGui": return { ResetOnSpawn: false }
    case "TextLabel": case "TextButton": return { ...text, ...(n.class === "TextButton" ? { Text: n.name, BackgroundColor3: [0.15, 0.35, 0.6] } : { Text: "" }), ...(on_screen ? { Position: at, Size: size } : { Position: [[i / 3, 0], [0, 0]], Size: [[1 / 3, -4], [1, 0]] }) }
    case "ScrollingFrame": return { Position: [[0.5, -200], [0.3, 0]], Size: [[0, 400], [0, 220]], BackgroundTransparency: 0.5, CanvasSize: [[0, 0], [0, 0]], AutomaticCanvasSize: "Y" }
    case "Frame": return { Size: [[1, -10], [0, 60]], BackgroundTransparency: 0.5 }
    case "InputAction": return { Type: "Bool" }
    case "ModuleScript": return { Source: "return function(_thing: Instance, _text: string) end\n" }
  }
  return {}
}
function model(nodes: Node[], n: Node, parent?: Node, i = 0): Model {
  const properties = look(n, parent, i), attributes: Record<string, unknown> = {}
  for (const [k, v] of n.vals) if (k.startsWith(":")) properties[k.slice(1)] = plain(v); else attributes[k] = plain(v)
  if (n.tags.length) properties.Tags = n.tags
  const children = below(nodes, n.path).map((c, i) => ({ name: c.name, ...model(nodes, c, n, i) }))
  // the cards of a list stand under one another
  if (n.class === "ScrollingFrame") children.push({ name: "Under", className: "UIListLayout", properties: { SortOrder: "LayoutOrder", Padding: [0, 6] } })
  return { className: n.class, properties, attributes, children }
}

/// What the text names and this model file lacks. A child may stand deeper than in the text.
function lacks(nodes: Node[], n: Node, m: Model, file: string): string[] {
  const out: string[] = []
  const inside = (m: Model): Model[] => (m.children ?? []).flatMap(c => [c, ...inside(c)])
  for (const [k, v] of n.vals) if (!k.startsWith(":") && JSON.stringify(m.attributes?.[k]) !== JSON.stringify(plain(v))) out.push(`${file}: \`${n.name}\` has no attribute ${k}=${JSON.stringify(plain(v))}`)
  for (const c of below(nodes, n.path)) {
    const there = inside(m).find(x => x.name === c.name && x.className === c.class), other = inside(m).find(x => x.name === c.name)
    if (there) out.push(...lacks(nodes, c, there, file))
    else out.push(`${file}: \`${n.name}\` has no ${c.class} \`${c.name}\` in it${other ? `, but a ${other.className} with that name` : ""}`)
  }
  return out
}

/// Properties that do not exist, and those with the wrong kind of value: gate would refuse the whole push.
const KIND: Record<string, string> = { string: "string", ProtectedString: "string", bool: "boolean", float: "number", double: "number", int: "number", int64: "number" }
const classes = api()
function odd(m: Model, at: string): string[] {
  const out: string[] = [], props = classes.get(m.className)
  if (!props) return [`${at}: there is no class ${m.className}`]
  for (const [k, v] of Object.entries(m.properties ?? {})) {
    if (k === "Tags" || k === "Source") { if (k === "Source" ? typeof v !== "string" : !Array.isArray(v)) out.push(`${at}.${k} has to be ${k === "Source" ? "a text" : "a list of names"}`); continue }
    const want = props.find(p => p.name === k)?.type
    if (!want) out.push(`${at}: a ${m.className} has no ${k}`)
    else if (KIND[want] && typeof v !== KIND[want]) out.push(`${at}.${k} has to be a ${KIND[want]}, and it is ${JSON.stringify(v)}`)
  }
  return [...out, ...(m.children ?? []).flatMap(c => odd(c, `${at}.${c.name}`))]
}

export type Out = { files: Map<string, string>; tree: Record<string, any>; wrong: string[]; made: string[] }
/// The files for .out, what the project file has to map, and what does not fit.
export function place_files(game: string, nodes: Node[], grown: unknown): Out {
  const files = new Map<string, string>(), tree: Record<string, any> = { $className: "DataModel" }, wrong: string[] = [], made: string[] = []
  const service = (name: string) => tree[name] ??= { $className: name }
  service("Workspace").$properties = { AuthorityMode: "Server" }
  service("ReplicatedStorage").Blood = { $path: ".out/Blood" }
  for (const s of nodes.filter(n => !n.path.includes("."))) {
    if (s.name === "Workspace") continue
    if (s.vals.length) service(s.name).$attributes = Object.fromEntries(s.vals.filter(([k]) => !k.startsWith(":")).map(([k, v]) => [k, plain(v)]))
    for (const n of below(nodes, s.path)) {
      const file = `${n.name}.model.json`, own = `${game}/models/${file}`
      service(s.name)[n.name] = { $path: `.out/${file}` }
      if (existsSync(own)) {
        const text = readFileSync(own, "utf8")
        try { const own = JSON.parse(text); wrong.push(...lacks(nodes, n, own, `models/${file}`), ...odd(own, `models/${file}: ${n.name}`)) } catch (e) { wrong.push(`models/${file} is no JSON: ${e}`) }
        files.set(file, text)
      } else { made.push(n.path); files.set(file, JSON.stringify(model(nodes, n), null, "\t") + "\n") }
    }
  }
  const world = nodes.filter(n => n.path.startsWith("Workspace."))
  files.set("plain.luau", `${read(`${here}/plain.luau`)}\nreturn build(game:GetService("HttpService"):JSONDecode([==[${JSON.stringify({ nodes: world, grown })}]==]))\n`)
  return { files, tree, wrong, made }
}
