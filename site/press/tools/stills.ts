// bun stills.ts WASM OUT [NAME ..]   writes pictures of shots/root.blood as PNG, through the page's dot screen in software.
import { deflateSync } from "node:zlib"
const [file, out, ...only] = process.argv.slice(2)
/// name, which picture, its size in css pixels, how far its sides and its top fade out
export const STILLS: [string, number, number, number, number, number][] = [
	["mech", 0, 1200, 660, 120, 70], ["kaiju", 1, 1200, 660, 120, 70], ["hall", 2, 1200, 660, 120, 70], ["fight", 3, 1200, 660, 120, 70],
	["above", 4, 1200, 660, 120, 70], ["door", 5, 1200, 660, 120, 70], ["shop", 6, 1200, 660, 120, 70], ["briefing", 7, 1200, 660, 120, 70],
	["part", 8, 1200, 660, 120, 70], ["blood", 9, 1200, 660, 120, 70],
	["plate", 10, 1200, 660, 120, 70], ["card", 11, 1200, 630, 0, 0],
	["phone-mech", 0, 390, 340, 30, 30], ["phone-above", 4, 390, 340, 30, 30], ["phone-fight", 3, 390, 340, 30, 30], ["all", 99, 1200, 660, 120, 70],
]
export const PITCH = 1.5
const crcs = Array.from({ length: 256 }, (_, n) => { let c = n; for (let i = 0; i < 8; i++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0 })
function chunk(name: string, d: Uint8Array) {
	const b = Buffer.alloc(12 + d.length); b.writeUInt32BE(d.length, 0); b.write(name, 4, "latin1"); b.set(d, 8)
	let c = 0xffffffff; for (let i = 4; i < 8 + d.length; i++) c = crcs[(c ^ b[i]!) & 255]! ^ (c >>> 8)
	b.writeUInt32BE((c ^ 0xffffffff) >>> 0, 8 + d.length); return b
}
export function png(rgb: Uint8Array, W: number, H: number): Buffer {
	const rows = new Uint8Array(H * (1 + W * 3)); for (let y = 0; y < H; y++) rows.set(rgb.subarray(y * W * 3, (y + 1) * W * 3), y * (1 + W * 3) + 1)
	const head = Buffer.alloc(13); head.writeUInt32BE(W, 0); head.writeUInt32BE(H, 4); head[8] = 8; head[9] = 2
	return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk("IHDR", head), chunk("IDAT", deflateSync(rows, { level: 9 })), chunk("IEND", new Uint8Array(0))])
}
const hash = (x: number, y: number) => { let n = (Math.imul(x, 374761393) + Math.imul(y, 668265263)) >>> 0; n = Math.imul(n ^ (n >>> 13), 1274126177) >>> 0; return ((n ^ (n >>> 16)) >>> 0) / 4294967296 }
const cut = (v: number, a: number, b: number) => Math.min(b, Math.max(a, v)), smooth = (a: number, b: number, v: number) => { const t = cut((v - a) / (b - a), 0, 1); return t * t * (3 - 2 * t) }
/// What the page's shader does with the bytes of `Print.finish`, on the page's black.
export function dots(cells: Uint8Array, cols: number, rows: number, W: number, H: number, fadeX = 0, fadeY = 0): Uint8Array {
	const px = 1 / PITCH, rgb = new Uint8Array(W * H * 3), base = [10, 10, 10], mix = (a: number[], b: number[], t: number) => a.map((v, i) => v + (b[i]! - v) * t)
	for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
		const ay = (y + 0.5) * px, row = Math.floor(ay + 0.5), u = (x + 0.5) * px - (row % 2) * 0.5, col = Math.floor(u + 0.5), o = (y * W + x) * 3; let a = 0, colour = base
		if (col >= 0 && col < cols && row < rows) {
			const i = (row * cols + col) * 4, near = smooth(0, 1, Math.min(col, W * px - col) / Math.max(fadeX * px, 0.001)) * smooth(0, 1, Math.min(row, H * px - row) / Math.max(fadeY * px, 0.001))
			const t = (cells[i]! / 255) * near * (1 + 0.16 * (hash(col, row) * 2 - 1))
			if (t >= 0.014) {
				const side = Math.min(1.08, Math.sqrt(t)), most = Math.min(1, side / px), cover = (d: number) => cut((0.5 * side - Math.abs(d)) / px + 0.5, 0, most)
				a = (t >= 0.97 ? 1 : cover(u - col) * cover(ay - row)) * Math.min(1, 3 * t); const hot = smooth(0.7, 1.1, t)
				colour = cells[i + 1]! > 127 ? mix([220, 31, 58], [255, 77, 97], hot) : mix([238, 236, 230], [255, 254, 252], hot)
			}
		}
		for (let k = 0; k < 3; k++) rgb[o + k] = Math.round(base[k]! * (1 - a) + colour[k]! * a)
	}
	return rgb
}
export async function open(path: string) {
	const { instance } = await WebAssembly.instantiate(await Bun.file(path).arrayBuffer(), {}), e = instance.exports as any
	e.__wasm_call_ctors?.()
	return { e, draw(which: number, w: number, h: number) { const n = w * h * 4, at = e.blood_alloc(n, 16) >>> 0; e.shot_draw(which, w, h, at, n); const bytes = new Uint8Array(e.memory.buffer, at, n).slice(); e.blood_free(at, n); return bytes } }
}
if (import.meta.main) {
	const it = await open(file!)
	for (const [name, which, W, H, fx, fy] of STILLS) {
		if (only.length && !only.includes(name)) continue
		const cols = Math.ceil(W / PITCH), rows = Math.ceil(H / PITCH), b = png(dots(it.draw(which, cols, rows), cols, rows, W, H, fx, fy), W, H)
		await Bun.write(`${out}/${name}.png`, b); console.log(name, `${W}x${H}`, `${cols}x${rows} cells`, b.length, "bytes")
	}
}
