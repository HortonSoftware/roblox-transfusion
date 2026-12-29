// bun measure.ts WASM   time per picture and size of the module. Each number is the best of seven rounds, so that other
// work on the computer does not count.
import { gzipSync } from "node:zlib"
import { open } from "./stills.ts"
const file = process.argv[2]!
const { e } = await open(file)
const bytes = new Uint8Array(await Bun.file(file).arrayBuffer())
console.log(`${file}: ${bytes.length} bytes, ${gzipSync(bytes, { level: 9 }).length} gzip`)
for (const [name, which, w, h] of [["hall, mech, kaiju, 12 crawlers", 99, 600, 330], ["the same on a phone", 99, 195, 170], ["mech alone", 0, 600, 330], ["mech against kaiju", 3, 600, 330], ["mech half full of blood", 9, 600, 330], ["mech on a plate, lamp on", 10, 600, 330], ["picture of links", 11, 800, 420]] as const) {
	const time = (n: number) => { const t = performance.now(); e.shot_time(which, w, h, n); return performance.now() - t }
	time(20)
	let best = Infinity
	for (let i = 0; i < 7; i++) best = Math.min(best, (time(45) - time(5)) / 40)
	console.log(`${name}, ${w} x ${h}: ${best.toFixed(2)} ms`)
}
