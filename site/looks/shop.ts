import type { Page } from "../look"

// Walks to the terminal, buys, is told why not, and sends the ask from afar as a changed game would.
export default async (p: Page) => {
  const buys = `[...document.querySelectorAll(".x-shop .buy")].map(b => b.textContent).join(" | ")`
  const lit = `[...document.querySelectorAll(".x-shop .ln.on")].map(l => l.textContent.trim().slice(0, 24)).join(" | ")`
  await p.until(`document.querySelector(".x-shop .bay canvas").width > 100`)
  await p.until(`${buys}.includes("Too far")`)
  await p.picture("", "#shop")
  await p.click(".x-shop .floor", 0.5, 0.5)
  await p.until(`${buys} === "buy | buy"`, 9000)
  await p.click(".x-shop .counter p:nth-child(2) button")
  await p.until(`${buys} === "You have it | You need 30 more"`)
  await p.picture("bought", "#shop")
  await p.click("#shop-tab-1")
  await p.click(".x-shop .counter p:nth-child(3) button")
  await p.until(`${lit}.includes("if by.kept.credits")`)
  await p.picture("cheat", "#shop")
}
