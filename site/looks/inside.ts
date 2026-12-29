import type { Page } from "../look"

// Every name leads to an exhibit that is there, when the whole page is built; no line runs into a second one on the desktop.
export default async (p: Page) => {
  const ids = await p.eval<string[]>(`[...document.querySelectorAll(".x-inside dt a")].map(a => a.getAttribute("href").slice(1))`)
  p.equal(ids.length, 13, "how many names lead somewhere")
  if (await p.eval(`document.querySelectorAll(".band").length > 12`)) for (const id of ids) p.equal(await p.eval(`!!document.getElementById("${id}")`), true, `there is #${id}`)
  if (p.kind !== "phone") p.equal(await p.eval(`[...document.querySelectorAll(".x-inside dd")].filter(e => e.getClientRects()[0].height > 30).map(e => e.textContent)`), [], "lines that do not fit into one")
  await p.picture("", "#inside")
}
