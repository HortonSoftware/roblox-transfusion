// bun site/look.ts shop              looks at the band `shop` as `blood run start.page.main -- --only shop` left it: plays looks/shop.ts in a desktop window, on a
//                                    phone and for somebody who wants no motion. Pictures land in site/.cache/looks/
// bun site/look.ts shop --desktop    only there; also --phone, --calm
// bun site/look.ts shop,boost        a build with several bands: plays the look of each
// bun site/look.ts                   every look on the finished site in docs/
// bun site/look.ts shop --in FOLDER  this look on a finished site that lies elsewhere
//   more: --keep   leaves the server up and prints the address, for a browser of your own
//
// The site is served like GitHub Pages does it: under /roblox-transfusion/, gzip, 404.html for what is not there. Chrome has no window,
// no sound and a profile of its own, and only this one is ended.
import { existsSync, mkdirSync, readFileSync, rmSync, statSync } from "node:fs"
import { gzipSync } from "node:zlib"
import { BANDS, SITE } from "./bands"

const site = import.meta.dir.replace(/\\/g, "/"), cache = `${site}/.cache`
export const sleep = (ms: number) => new Promise<void>(r => setTimeout(r, ms))

const TYPES: Record<string, string> = { html: "text/html; charset=utf-8", css: "text/css; charset=utf-8", js: "application/javascript; charset=utf-8", wasm: "application/wasm", svg: "image/svg+xml", png: "image/png", webp: "image/webp", jpg: "image/jpeg", woff2: "font/woff2", xml: "application/xml", txt: "text/plain; charset=utf-8", json: "application/json" }
export function serve(dist: string) {
  const zipped = new Map<string, Uint8Array<ArrayBuffer>>()
  const give = (path: string, status: number, zip: boolean) => {
    const kind = path.split(".").pop()!, raw = readFileSync(`${dist}/${path}`), headers: Record<string, string> = { "content-type": TYPES[kind] ?? "application/octet-stream", "cache-control": "max-age=600" }
    if (!zip || !/^(html|css|js|wasm|svg|xml|txt|json)$/.test(kind)) return new Response(new Uint8Array(raw), { status, headers })
    if (!zipped.has(path)) zipped.set(path, new Uint8Array(gzipSync(raw)))
    return new Response(zipped.get(path)!, { status, headers: { ...headers, "content-encoding": "gzip" } })
  }
  const server = Bun.serve({
    hostname: "127.0.0.1", port: 0, fetch(req) {
      const url = new URL(req.url), base = `/${SITE.base}`, zip = (req.headers.get("accept-encoding") ?? "").includes("gzip")
      if (url.pathname === base) return new Response(null, { status: 301, headers: { location: `${base}/` } })
      if (!url.pathname.startsWith(`${base}/`)) return new Response("not this site", { status: 404 })
      const path = decodeURIComponent(url.pathname.slice(base.length + 1)), file = path === "" || path.endsWith("/") ? `${path}index.html` : path
      if (!file.includes("..") && existsSync(`${dist}/${file}`) && statSync(`${dist}/${file}`).isFile()) return give(file, 200, zip)
      return give("404.html", 404, zip)
    },
  })
  return { url: `http://127.0.0.1:${server.port}/${SITE.base}/`, stop: () => server.stop(true) }
}

type Any = any // eslint-disable-line
/** One tab, driven over the DevTools protocol. */
export class Page {
  /** Everything that went wrong in the page: exceptions, errors and warnings of the console, files that did not come. */
  log: string[] = []
  /** What a look found to be otherwise than it said. */
  wrong: string[] = []
  private waits = new Map<number, { ok: (v: Any) => void; no: (e: Any) => void }>()
  private on = new Map<string, ((p: Any) => void)[]>()
  private static next = 1
  constructor(private ws: WebSocket, private session: string, public name = "", public kind: "desktop" | "phone" | "calm" = "desktop") {
    ws.addEventListener("message", e => {
      const d = JSON.parse(String((e as MessageEvent).data))
      if ((d.sessionId ?? "") !== this.session) return
      const w = this.waits.get(d.id)
      if (w) { this.waits.delete(d.id); d.error ? w.no(new Error(JSON.stringify(d.error))) : w.ok(d.result) } else if (d.method) for (const f of this.on.get(d.method) ?? []) f(d.params)
    })
  }
  send(method: string, params: Any = {}): Promise<Any> {
    const id = Page.next++
    return new Promise((ok, no) => { this.waits.set(id, { ok, no }); this.ws.send(JSON.stringify({ id, method, params, ...(this.session ? { sessionId: this.session } : {}) })) })
  }
  listen(method: string, f: (p: Any) => void) { this.on.set(method, [...(this.on.get(method) ?? []), f]) }

  /** Runs JavaScript in the page and gives back its value. */
  async eval<T = Any>(js: string): Promise<T> {
    const r = await this.send("Runtime.evaluate", { expression: js, awaitPromise: true, returnByValue: true })
    if (r.exceptionDetails) throw new Error(`${js.slice(0, 200)}\n${r.exceptionDetails.exception?.description ?? r.exceptionDetails.text}`)
    return r.result.value
  }
  /** Waits until an expression is true, 8 seconds at most, and notes it when it does not become so. */
  async until(js: string, ms = 8000) {
    for (const end = performance.now() + ms; performance.now() < end; await sleep(40)) if (await this.eval(js).catch(() => false)) return true
    this.wrong.push(`never came true in ${ms / 1000} s: ${js}`)
    return false
  }
  text(sel: string): Promise<string> { return this.eval(`document.querySelector(${JSON.stringify(sel)})?.innerText ?? "(no ${sel})"`) }
  /** Notes when the text of `sel` does not hold `part`, waiting for it. */
  says(sel: string, part: string) { return this.until(`(document.querySelector(${JSON.stringify(sel)})?.innerText ?? "").includes(${JSON.stringify(part)})`) }
  equal(is: unknown, should: unknown, what = "") { if (JSON.stringify(is) !== JSON.stringify(should)) this.wrong.push(`${what} is ${JSON.stringify(is)}, not ${JSON.stringify(should)}`) }

  /** Where something is in the window, after it was scrolled into it. */
  async spot(sel: string, x = 0.5, y = 0.5): Promise<[number, number]> {
    const at = await this.eval<[number, number] | null>(`(() => { const e = document.querySelector(${JSON.stringify(sel)}); if (!e) return null; let r = e.getBoundingClientRect(); if (r.top < 0 || r.bottom > innerHeight) { e.scrollIntoView({ block: "center", behavior: "instant" }); r = e.getBoundingClientRect() } return [r.left + r.width * ${x}, r.top + r.height * ${y}] })()`)
    if (!at) throw new Error(`there is no ${sel}`)
    return at
  }
  async move(sel: string, x = 0.5, y = 0.5) { const [a, b] = await this.spot(sel, x, y); await this.send("Input.dispatchMouseEvent", { type: "mouseMoved", x: a, y: b }) }
  /** A click, or on a phone a tap; `x` and `y` say where in it, from 0 to 1. */
  async click(sel: string, x = 0.5, y = 0.5) {
    const [a, b] = await this.spot(sel, x, y)
    if (this.kind === "phone") { await this.send("Input.dispatchTouchEvent", { type: "touchStart", touchPoints: [{ x: a, y: b }] }); await sleep(30); await this.send("Input.dispatchTouchEvent", { type: "touchEnd", touchPoints: [] }); return }
    for (const type of ["mouseMoved", "mousePressed", "mouseReleased"]) await this.send("Input.dispatchMouseEvent", { type, x: a, y: b, button: type === "mouseMoved" ? "none" : "left", clickCount: type === "mouseMoved" ? 0 : 1 })
  }
  /** Holds a key down until the function it gives back is called: `const up = await p.down("w")`. */
  async down(key: string) {
    const code = key === " " ? "Space" : /^[a-z]$/i.test(key) ? `Key${key.toUpperCase()}` : key, vk = ({ ArrowLeft: 37, ArrowUp: 38, ArrowRight: 39, ArrowDown: 40, Enter: 13, Tab: 9, Escape: 27, Home: 36, End: 35, " ": 32 } as Record<string, number>)[key] ?? key.toUpperCase().charCodeAt(0)
    const told = { key, code, windowsVirtualKeyCode: vk }
    await this.send("Input.dispatchKeyEvent", { type: key.length === 1 || key === "Enter" ? "keyDown" : "rawKeyDown", ...told, ...(key.length === 1 ? { text: key } : key === "Enter" ? { text: "\r" } : {}) })
    return () => this.send("Input.dispatchKeyEvent", { type: "keyUp", ...told })
  }
  async key(key: string) { await (await this.down(key))() }
  scroll(y: number) { return this.eval(`scrollTo({ top: ${y}, behavior: "instant" })`) }

  /** A picture: of the window, or of one element whatever its size, with some room around it. */
  async picture(what = "", sel = "", room = 24) {
    mkdirSync(`${cache}/looks`, { recursive: true })
    const file = `${cache}/looks/${this.name}-${this.kind}${what ? `-${what}` : ""}.png`
    let clip: Any
    if (sel) {
      const r = await this.eval<{ x: number; y: number; width: number; height: number } | null>(`(() => { const e = document.querySelector(${JSON.stringify(sel)}); if (!e) return null; const r = e.getBoundingClientRect(); return { x: r.left + scrollX, y: r.top + scrollY, width: r.width, height: r.height } })()`)
      if (!r) throw new Error(`there is no ${sel}`)
      clip = { x: Math.max(0, r.x - room), y: Math.max(0, r.y - room), width: r.width + 2 * room, height: Math.min(6000, r.height + 2 * room), scale: 1 }
    }
    // For a picture larger than the window Chrome makes the window larger, and a long page then stands somewhere else.
    const at = await this.eval<number>("scrollY")
    const r = await this.send("Page.captureScreenshot", { format: "png", ...(clip ? { clip, captureBeyondViewport: true } : {}) })
    if (clip) await this.scroll(at)
    await Bun.write(file, Buffer.from(r.data, "base64"))
    console.log(`       ${file}`)
    return file
  }
  /** Frames and script while `work` runs: how long the longest frame was, and what share of the time the page computed. */
  async busy(work: () => Promise<unknown>) {
    await this.send("Performance.enable")
    const read = async () => Object.fromEntries((await this.send("Performance.getMetrics")).metrics.map((m: Any) => [m.name, m.value])) as Record<string, number>
    await this.eval(`(() => { const g = window.__f = { t: 0, n: 0, long: 0, go: true }; const f = t => { if (g.t) { g.n++; g.long = Math.max(g.long, t - g.t) } g.t = t; if (g.go) requestAnimationFrame(f) }; requestAnimationFrame(f) })()`)
    const a = await read(); await work(); const b = await read(), f = await this.eval<{ n: number; long: number }>(`(__f.go = false, { n: __f.n, long: __f.long })`), s = b.Timestamp! - a.Timestamp!
    return { fps: f.n / s, longest_ms: f.long, script: (b.ScriptDuration! - a.ScriptDuration!) / s, all: (b.TaskDuration! - a.TaskDuration!) / s }
  }
}

const SIZES = { desktop: { width: 1440, height: 900, deviceScaleFactor: 1, mobile: false }, phone: { width: 390, height: 844, deviceScaleFactor: 2, mobile: true }, calm: { width: 1440, height: 900, deviceScaleFactor: 1, mobile: false } }
export async function chrome() {
  const exe = [process.env.CHROME, "C:/Program Files/Google/Chrome/Application/chrome.exe", "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"].find(f => f && existsSync(f))
  if (!exe) throw new Error("there is no Chrome here; CHROME names another one")
  const dir = `${cache}/chrome/${process.pid}`
  mkdirSync(dir, { recursive: true })
  const p = Bun.spawn([exe, "--headless=new", "--mute-audio", `--user-data-dir=${dir}`, "--remote-debugging-port=0", "--remote-debugging-address=127.0.0.1", "--no-first-run", "--no-default-browser-check", "--disable-sync", "--disable-extensions", "--disable-background-networking", "--disable-component-update", "--disable-default-apps", "--hide-scrollbars", "--force-color-profile=srgb", "about:blank"], { stdout: "ignore", stderr: "ignore", stdin: "ignore" })
  let at: string[] = []
  for (let i = 0; i < 200 && at.length < 2; i++) { await sleep(100); if (existsSync(`${dir}/DevToolsActivePort`)) at = readFileSync(`${dir}/DevToolsActivePort`, "utf8").trim().split("\n") }
  if (at.length < 2) { p.kill(); throw new Error("Chrome did not open its port") }
  const ws = new WebSocket(`ws://127.0.0.1:${at[0].trim()}${at[1].trim()}`)
  await new Promise<void>((ok, no) => { ws.addEventListener("open", () => ok()); ws.addEventListener("error", () => no(new Error("Chrome does not talk"))) })
  const root = new Page(ws, "")
  return {
    async open(url: string, name: string, kind: Page["kind"], scroll_to = "") {
      const { targetId } = await root.send("Target.createTarget", { url: "about:blank" }), { sessionId } = await root.send("Target.attachToTarget", { targetId, flatten: true })
      const t = new Page(ws, sessionId, name, kind)
      for (const d of ["Page", "Runtime", "Network", "Log"]) await t.send(`${d}.enable`)
      t.listen("Runtime.exceptionThrown", e => t.log.push(`exception: ${e.exceptionDetails?.exception?.description ?? e.exceptionDetails?.text}`))
      t.listen("Runtime.consoleAPICalled", e => { if (e.type === "error" || e.type === "warning") t.log.push(`${e.type}: ${e.args.map((a: Any) => a.value ?? a.description).join(" ")}`) })
      t.listen("Log.entryAdded", e => { if (e.entry.level === "error" || e.entry.level === "warning") t.log.push(`${e.entry.level}: ${e.entry.text} ${e.entry.url ?? ""}`) })
      await t.send("Emulation.setDeviceMetricsOverride", SIZES[kind])
      if (kind === "phone") await t.send("Emulation.setTouchEmulationEnabled", { enabled: true })
      if (kind === "calm") await t.send("Emulation.setEmulatedMedia", { features: [{ name: "prefers-reduced-motion", value: "reduce" }] })
      const loaded = new Promise<void>(ok => t.listen("Page.loadEventFired", () => ok()))
      await t.send("Page.navigate", { url })
      await Promise.race([loaded, sleep(20_000)])
      await t.eval("document.fonts.ready.then(() => 1)")
      if (scroll_to) await t.eval(`document.querySelector(${JSON.stringify(scroll_to)})?.scrollIntoView({ block: "start", behavior: "instant" })`)
      await sleep(700)
      return Object.assign(t, { close: () => root.send("Target.closeTarget", { targetId }) })
    },
    async end() {
      await Promise.race([root.send("Browser.close").catch(() => {}), sleep(3000)])
      await Promise.race([p.exited, sleep(3000)])
      if (p.exitCode === null) p.kill()
      await sleep(300)
      try { rmSync(dir, { recursive: true, force: true }) } catch {}
    },
  }
}

if (import.meta.main) {
  const args = process.argv.slice(2), at = args.indexOf("--in"), here = at < 0 ? undefined : args.splice(at, 2)[1], only = args.find(a => !a.startsWith("--")), names = only?.split(",") ?? BANDS.flatMap(b => [b.name, ...(b.also ?? []).map(i => i.name)])
  // a second exhibit of a band is built with its band
  const home = (n: string) => BANDS.find(b => b.also?.some(i => i.name === n))?.name ?? n
  const dist = here ?? (only ? `${cache}/dev/${[...new Set(only.split(",").map(home))].join()}/dist` : `${site}/../docs`)
  if (!existsSync(`${dist}/index.html`)) { console.error(`${dist} holds no site: first blood run start.page.main${only ? ` -- --only ${only}` : ""}`); process.exit(1) }
  const s = serve(dist)
  if (args.includes("--keep")) { console.log(s.url); await new Promise(() => {}) }
  const kinds = (["desktop", "phone", "calm"] as const).filter(k => !args.some(a => /^--(desktop|phone|calm)$/.test(a)) || args.includes(`--${k}`)), c = await chrome()
  let bad = 0
  try {
    for (const name of names) for (const kind of kinds) {
      const t = await c.open(s.url, name, kind, `#${name}`), play = `${site}/looks/${name}.ts`
      try { existsSync(play) ? await (await import(play)).default(t) : await t.picture("", `#${name}`) } catch (e) { t.wrong.push((e as Error).message) }
      // Nothing may be wider than the window: it would make the whole page slide sideways.
      const wide = await t.eval<number>("document.documentElement.scrollWidth - document.documentElement.clientWidth")
      if (wide > 0) t.wrong.push(`the page is ${wide} px wider than the window`)
      const all = [...t.wrong, ...t.log.map(l => `the page says ${l}`)]
      bad += all.length
      console.log(`${all.length ? "WRONG" : "  ok "}  ${name}, ${kind}${all.map(a => `\n       ${a}`).join("")}`)
      await t.close()
    }
  } finally { await c.end(); s.stop() }
  process.exit(bad ? 1 : 0)
}
