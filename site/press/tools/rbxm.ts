// Reads the blocks out of a Roblox model file (.rbxm): where each stands, how large it is, what shape and colour it has.
export type Part = { name: string, path: string, cls: string, shape: "box" | "wedge" | "rod" | "ball", size: number[], at: number[], turn: number[], color: number[], material: number, clear: number }

function lz4(src: Uint8Array, size: number): Uint8Array {
	const out = new Uint8Array(size); let s = 0, d = 0
	while (s < src.length) {
		const token = src[s++]!; let lit = token >> 4
		if (lit === 15) for (let b = 255; b === 255;) { b = src[s++]!; lit += b }
		out.set(src.subarray(s, s + lit), d); s += lit; d += lit
		if (s >= src.length) break
		const back = src[s]! | (src[s + 1]! << 8); s += 2
		let run = (token & 15) + 4
		if ((token & 15) === 15) for (let b = 255; b === 255;) { b = src[s++]!; run += b }
		for (let i = 0; i < run; i++) { out[d] = out[d - back]!; d++ }
	}
	return out
}

class Read {
	at = 0; view: DataView
	constructor(public b: Uint8Array) { this.view = new DataView(b.buffer, b.byteOffset, b.byteLength) }
	u8() { return this.b[this.at++]! }
	u32() { const v = this.view.getUint32(this.at, true); this.at += 4; return v }
	f32() { const v = this.view.getFloat32(this.at, true); this.at += 4; return v }
	str() { const n = this.u32(), t = this.b.subarray(this.at, this.at + n); this.at += n; return new TextDecoder().decode(t) }
	// four bytes of each number stand apart: all first bytes, then all second ones
	words(n: number) { const o: number[] = []; for (let i = 0; i < n; i++) o.push(((this.b[this.at + i]! << 24) | (this.b[this.at + n + i]! << 16) | (this.b[this.at + 2 * n + i]! << 8) | this.b[this.at + 3 * n + i]!) >>> 0); this.at += 4 * n; return o }
	ints(n: number) { return this.words(n).map(x => (x >>> 1) ^ -(x & 1)) }
	refs(n: number) { let sum = 0; return this.ints(n).map(x => sum += x) }
	floats(n: number) { const f = new DataView(new ArrayBuffer(4)); return this.words(n).map(x => { f.setUint32(0, ((x >>> 1) | ((x & 1) << 31)) >>> 0); return f.getFloat32(0) }) }
}

// the 24 straight turns have a number of their own: which way the part's right and up look
const FACES = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [-1, 0, 0], [0, -1, 0], [0, 0, -1]]
function straight(id: number): number[] {
	const n = id - 1, x = FACES[Math.floor(n / 6)]!, y = FACES[n % 6]!
	const z = [x[1]! * y[2]! - x[2]! * y[1]!, x[2]! * y[0]! - x[0]! * y[2]!, x[0]! * y[1]! - x[1]! * y[0]!]
	return [x[0]!, y[0]!, z[0]!, x[1]!, y[1]!, z[1]!, x[2]!, y[2]!, z[2]!]
}

export async function read(file: string): Promise<Part[]> {
	const b = new Uint8Array(await Bun.file(file).arrayBuffer()), r = new Read(b); r.at = 32
	const kinds = new Map<number, { cls: string, refs: number[] }>(), props = new Map<number, Record<string, any>>(), up = new Map<number, number>()
	for (;;) {
		const name = new TextDecoder().decode(b.subarray(r.at, r.at + 4)).replace(/\0/g, ""); r.at += 4
		const packed = r.u32(), full = r.u32(); r.u32()
		if (name === "END") break
		const raw = b.subarray(r.at, r.at + (packed || full)); r.at += packed || full
		const zstd = raw[0] === 0x28 && raw[1] === 0xb5 && raw[2] === 0x2f && raw[3] === 0xfd
		const c = new Read(packed === 0 ? raw : zstd ? new Uint8Array(Bun.zstdDecompressSync(raw)) : lz4(raw, full))
		if (name === "INST") { const id = c.u32(), cls = c.str(); c.u8(); const n = c.u32(), refs = c.refs(n); kinds.set(id, { cls, refs }); for (const x of refs) props.set(x, { cls }) }
		else if (name === "PRNT") { c.u8(); const n = c.u32(), kids = c.refs(n), above = c.refs(n); kids.forEach((k, i) => up.set(k, above[i]!)) }
		else if (name === "PROP") {
			const kind = kinds.get(c.u32())!, key = c.str(), type = c.u8(), refs = kind.refs, n = refs.length
			const give = (v: any[]) => refs.forEach((x, i) => props.get(x)![key] = v[i])
			if (type === 1 && key === "Name") give(refs.map(() => c.str()))
			else if (type === 4) give(c.floats(n))
			else if (type === 14) { const x = c.floats(n), y = c.floats(n), z = c.floats(n); give(x.map((v, i) => [v, y[i], z[i]])) }
			else if (type === 16) {
				const turns = refs.map(() => { const id = c.u8(); return id ? straight(id) : Array.from({ length: 9 }, () => c.f32()) })
				const x = c.floats(n), y = c.floats(n), z = c.floats(n); give(turns.map((turn, i) => ({ turn, at: [x[i], y[i], z[i]] })))
			}
			else if (type === 18) give(c.words(n))
			else if (type === 26) { const x = c.b.subarray(c.at, c.at + 3 * n); give(refs.map((_, i) => [x[i], x[n + i], x[2 * n + i]])) }
		}
	}
	const kids = new Map<number, any[]>(); for (const [k, p] of up) (kids.get(p) ?? kids.set(p, []).get(p)!).push(props.get(k))
	const out: Part[] = []
	for (const [id, p] of props) {
		if (!p.CFrame || !p.size) continue
		const way: string[] = []; for (let x: number | undefined = id; x !== undefined && props.has(x); x = up.get(x)) way.unshift(props.get(x)!.Name)
		const egg = (kids.get(id) ?? []).some(k => k.cls === "SpecialMesh")
		const shape = egg ? "ball" : p.cls === "WedgePart" ? "wedge" : p.shape === 2 ? "rod" : p.shape === 0 ? "ball" : "box"
		out.push({ name: p.Name, path: way.join("."), cls: p.cls, shape, size: p.size, at: p.CFrame.at, turn: p.CFrame.turn, color: p.Color3uint8 ?? [160, 160, 160], material: p.Material ?? 0, clear: p.Transparency ?? 0 })
	}
	return out
}

if (import.meta.main) for (const f of process.argv.slice(2)) {
	const all = await read(f), seen = all.filter(p => p.clear < 1)
	const shapes: Record<string, number> = {}; for (const p of seen) shapes[p.shape] = (shapes[p.shape] ?? 0) + 1
	console.log(f.split(/[\\/]/).at(-1), all.length, "parts,", seen.length, "seen", JSON.stringify(shapes))
	console.log("  " + [...new Set(seen.map(p => p.path.split(".").slice(0, 2).join(".")))].slice(0, 14).join(", "))
}
