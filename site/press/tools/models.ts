// bun models.ts [OUT]   writes the press's models.blood: the gym's own blocks, read out of its Roblox models. FRAMEWORK is the
// folder of the repository, if this file does not lie in it at site/press/tools.
// What moves on its own is a model of its own, so that the press can move it. Every model stands on the floor at 0, 0, 0
// and looks to -Z, except the hall, which stays where it is. Letters and lamps' light are not blocks and stay out.
import { read, type Part } from "./rbxm.ts"
const UNITS = `${process.env.FRAMEWORK ?? `${import.meta.dir}/../../..`}/games/gym/world/units`
const SMALL = 0.12 // a block no wider than this in any two directions is less than a cell from everywhere: left out
type V = number[]
const seen = async (unit: string) => (await read(`${UNITS}/${unit}.rbxm`)).filter(p => p.clear < 1)
const mid = (p: V, t: V, v: V) => [0, 1, 2].map(i => p[i]! + t[i * 3]! * v[0]! + t[i * 3 + 1]! * v[1]! + t[i * 3 + 2]! * v[2]!)
const times = (a: V, b: V) => [0, 1, 2].flatMap(r => [0, 1, 2].map(c => a[r * 3]! * b[c]! + a[r * 3 + 1]! * b[3 + c]! + a[r * 3 + 2]! * b[6 + c]!))
const back = (t: V) => [t[0]!, t[3]!, t[6]!, t[1]!, t[4]!, t[7]!, t[2]!, t[5]!, t[8]!]
const facing = (x: number, z: number) => { const l = Math.hypot(x, z), b = [-x / l, 0, -z / l]; return [b[2]!, 0, b[0]!, 0, 1, 0, -b[0]!, 0, b[2]!] }

/// The blocks as they are for somebody who stands at `at` and looks to `x`, `z`.
const own = (all: Part[], at: V, x: number, z: number) => { const t = back(facing(x, z)); return all.map(p => ({ ...p, at: mid([0, 0, 0], t, p.at.map((v, i) => v - at[i]!)), turn: times(t, p.turn) })) }
/// A long block in pieces no longer than `most`, so that a wall can be bright under a lamp and dark beside it.
const pieces = (p: Part, most: number): Part[] => {
	const long = p.size.indexOf(Math.max(...p.size)), n = Math.ceil(p.size[long]! / most)
	return Array.from({ length: n }, (_, i) => { const size = [...p.size], v = [0, 0, 0]; size[long] = p.size[long]! / n; v[long] = ((i + 0.5) / n - 0.5) * p.size[long]!; return { ...p, size, at: mid(p.at, p.turn, v) } })
}
const grey = (p: Part) => (0.3 * p.color[0]! + 0.59 * p.color[1]! + 0.11 * p.color[2]!) / 255
const NEON = 288

const turns = new Map<string, number>(), table: V[] = []
const turn = (t: V) => { const r = t.map(x => Math.round(x * 10000)), k = r.join(); if (!turns.has(k)) { turns.set(k, table.length); table.push(r) } return turns.get(k)! }
turn([1, 0, 0, 0, 1, 0, 0, 0, 1])
const kinds = { box: 0, wedge: 1, rod: 2, ball: 3 }
function pack(p: Part & { lit?: number }): V {
	let size = [...p.size], t = [...p.turn]
	const straight = t.every(x => Math.abs(x) < 0.001 || Math.abs(x) > 0.999)
	if (straight && (p.shape === "box" || p.shape === "ball")) { size = [0, 1, 2].map(r => Math.abs(t[r * 3]!) * p.size[0]! + Math.abs(t[r * 3 + 1]!) * p.size[1]! + Math.abs(t[r * 3 + 2]!) * p.size[2]!); t = [1, 0, 0, 0, 1, 0, 0, 0, 1] }
	else if (straight && p.shape === "rod") t = Math.abs(t[0]!) > 0.9 ? [1, 0, 0, 0, 1, 0, 0, 0, 1] : Math.abs(t[3]!) > 0.9 ? [0, -1, 0, 1, 0, 0, 0, 0, 1] : [0, 0, 1, 0, 1, 0, -1, 0, 0]
	const [r, g] = p.color as [number, number, number], red = r > g * 1.5 && r > 120, glow = p.material === NEON
	return [kinds[p.shape] + (red ? 4 : 0) + (glow ? 8 : 0), Math.round(Math.min(1, grey(p) * (p.lit ?? 1)) * 255), turn(t), ...size.map(x => Math.round(x * 100)), ...p.at.map(x => Math.round(x * 100))]
}

const hall = await seen("hall"), spot = await seen("mechspot"), door = await seen("doorspot").then(all => all.map(p => ({ ...p, lit: /Wall$/.test(p.path) ? 1.3 : 2.2 }))), shop = await seen("shopspot"), brief = await seen("briefingspot")
const has = (all: Part[], what: RegExp) => all.filter(p => what.test(p.path)), not = (all: Part[], what: RegExp) => all.filter(p => !what.test(p.path))
// Lamps are aimed at these two and at the door, so their paint is lighter than it is by itself.
const mech = own(has(spot, /\.Mech\./), [0, 0, -20], 0, -1).map(p => ({ ...p, lit: 1.12 })), kaiju = own(has(spot, /\.Kaiju\./), [0, 0, -70], 0, 1).map(p => ({ ...p, lit: 1.2 }))
const at = (all: Part[], side: number) => all.filter(p => p.at[0]! * side > 0)
const LEG = /\.(Sole|Toe|Ankle|Shin|ShinPlate|Knee|Piston)$/, THIGH = /\.Thigh$/, FORE = /\.(Elbow|Forearm)$/, FIST = /\.(Cuff|Fist|Knuckles|Thumb)$/, UPPER = /\.UpperArm$/
// What one can point at: the parts that carry a field of the game's struct.
const LAMP = /\.HeadLamp$/, LENS = /\.Lens$/, SEAT = /\.(Seat|SeatBack|Dash|Dials)$/, MOTOR = /\.(Engine|Grill\d|Exhaust|Ember)$/
const FRONT = /\.(Chest|Hump|Neck|Skull|Snout|Brow|Eye|Fang|Horn|Shoulder|ShoulderShell|UpperArm|Forearm|Paw|Claw\d|Crack[LR]\d|Spine[LR]\d|Fin[123](Front|Back))$/, JAW = /\.(Jaw|Throat|Tusk)$/
const LEAF = /\.(Leaf|LeafLow|LeafHigh|Window|BackRib|Seal|LeafWarning)$/, DOOR = [100, 0, -30], SHOP = [-100, 0, -30], DESK = [38, 0, -22], BOARD = [-20.5, 0, -9.5]

// The hall: what hangs over one's head is a model of its own, so that a view from above can leave it out.
const walls = [...await seen("wallnorth"), ...await seen("wallsouth")].map(p => ({ ...p, size: [308, 23, 1], at: [0, 11.5, p.at[2]! < 0 ? -135.5 : 55.5] }))
const room = [...not(hall, /\.Ground\.|\.(Bolt|LockerSlit|LockerSlit\d*)$/), ...walls].filter(p => p.size.filter(s => s < SMALL).length < 2)
const lamps = [...room, ...door, ...shop, ...spot].filter(p => p.material === NEON)
/// How much light a place in the hall gets: a little everywhere, more beside what shines. A wall gets less, or what stands
/// before it could not be seen.
const lit = (v: V) => { let sum = 0; for (const l of lamps) { const s = [...l.size].sort((a, b) => b - a), d = Math.hypot(...v.map((x, i) => x - l.at[i]!)); sum += (Math.min(s[0]! * s[1]!, 16) * 5) / (d * d + 40) } return 0.14 + Math.min(1.5, sum * 1.5) }
const placed = room.flatMap(p => p.path.includes(".Paint.") ? [p] : pieces(p, 34)).map(p => ({ ...p, lit: p.path.includes(".Paint.") ? 1 : lit(p.at) * ([...p.size].sort((a, b) => a - b)[1]! > 12 ? 0.45 : 1) }))
const over = (p: Part) => /\.(Roof|Lamps|Crane)\./.test(p.path) || p.at[1]! - Math.abs(p.turn[3]!) * p.size[0]! / 2 - Math.abs(p.turn[4]!) * p.size[1]! / 2 - Math.abs(p.turn[5]!) * p.size[2]! / 2 >= 18

const models: [string, string, Part[]][] = [
	["hall", "The hall without its floor (`Print.floor` draws that) and without what hangs over one's head.", placed.filter(p => !over(p))],
	["hall_over", "Roof, crane, lamps and high windows. A view from above leaves them out.", placed.filter(over)],
	["mech_body", "", not(mech, new RegExp([LEG, THIGH, FORE, FIST, UPPER, LAMP, LENS, SEAT, MOTOR].map(r => r.source).join("|")))],
	["mech_lamp", "", has(mech, LAMP)], ["mech_lens", "", has(mech, LENS)], ["mech_seat", "", has(mech, SEAT)], ["mech_motor", "", has(mech, MOTOR)],
	["mech_left_leg", "", at(has(mech, LEG), -1)], ["mech_right_leg", "", at(has(mech, LEG), 1)], ["mech_left_thigh", "", at(has(mech, THIGH), -1)], ["mech_right_thigh", "", at(has(mech, THIGH), 1)],
	["mech_left_arm", "", at(has(mech, UPPER), -1)], ["mech_right_arm", "", at(has(mech, UPPER), 1)], ["mech_left_forearm", "", at(has(mech, FORE), -1)], ["mech_right_forearm", "", at(has(mech, FORE), 1)], ["mech_left_fist", "", at(has(mech, FIST), -1)], ["mech_right_fist", "", at(has(mech, FIST), 1)],
	["kaiju_back", "", not(kaiju, new RegExp([FRONT, JAW].map(r => r.source).join("|")))], ["kaiju_front", "", has(kaiju, FRONT)], ["kaiju_jaw", "", has(kaiju, JAW)],
	["door_frame", "The hangar door's frame, the bay behind it and the board beside it.", own(not(door, LEAF), DOOR, 0, -1)], ["door_leaf", "", own(has(door, LEAF), DOOR, 0, -1)], ["door_lip", "", own(has(door, /\.Lip$/), DOOR, 0, -1)],
	["dock", "The tower beside the mech and the hoist over it. It stands where the mech stands.", own(has(spot, /\.Dock\./), [0, 0, -20], 0, -1)],
	["terminal", "The shop: its screen, the rack and the wall behind it.", own(shop, SHOP, 0, -1)],
	["desk", "The briefing's desk with its map. It looks at who stands before it.", own(has(brief, /\.Desk\.|Bench/), DESK, -0.6, 0.8)],
	["board", "A board on two legs, as stands beside every exhibit.", own(has(spot, /MechSpot\.Board/), BOARD, 0.6, 0.8)],
	["pad", "Where one comes in.", own(await seen("spawn"), [20, 0, 6], 0, -1)],
]
const row = (n: V) => n.join(",")
let text = `//! The gym's own blocks. Written by models.ts out of games/gym/world/units: never by hand.
//! Nine numbers a block: its shape (box, wedge, rod, ball) + 4 if red + 8 if it glows; how light it is, to 255; which turn;
//! its size and its middle, both x y z in hundredths of a stud.
namespace press
`
for (const [name, says, parts] of models) {
	const all = parts.map(pack).sort((a, b) => a[2]! - b[2]! || a[0]! - b[0]! || a[1]! - b[1]!)
	if (!all.length) throw new Error(`${name} is empty`)
	const lines: string[] = []; for (let i = 0; i < all.length; i += 6) lines.push("    " + all.slice(i, i + 6).map(row).join(", ") + ",")
	text += `\npriv const ${name.toUpperCase()}: [i16; ${all.length * 9}] = [\n${lines.join("\n")}\n]\n${says ? `/// ${says}\n` : ""}${says ? "pub" : "priv"} fn ${name}() -> Vec<Block> { unpacked(${name.toUpperCase()}) }\n`
	console.log(name.padEnd(18), String(all.length).padStart(4), "blocks")
}
text += `\n// The turns that the blocks name: nine numbers each, row by row, in ten thousandths.\npriv const TURNS: [i16; ${table.length * 9}] = [\n${table.map(t => "    " + row(t) + ",").join("\n")}\n]\n`
await Bun.write(process.argv[2] ?? `${import.meta.dir}/../models.blood`, text)
console.log(table.length, "turns,", text.length, "bytes of text")
