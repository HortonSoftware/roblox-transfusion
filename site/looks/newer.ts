import type { Page } from "../look"
import { sends } from "./fresh"

// The second file of the band `fresh`: there, and back again, by keyboard the second time.
export default async (p: Page) => {
  await p.eval(`document.querySelector("#fresh").scrollIntoView({ block: "start", behavior: "instant" })`)
  await p.until(`document.querySelector(".fresh-it .track canvas").width > 100`)
  await sends(p, "fresh", "newer", 48)
  // The keyboard goes along, to the number that can be changed next.
  await p.until(`document.activeElement.matches(".newer-it .number")`)
  await Bun.sleep(900)
  await sends(p, "newer", "fresh", 24)
  await p.until(`document.activeElement.matches(".fresh-it .number")`)
  await Bun.sleep(900)
  await p.picture("back", "#fresh")
  await p.key("Enter")
  await p.says(".fresh-it .number", "48.0")
  await p.key("Tab")
  await p.key("Enter")
  await p.until(`document.querySelector(".fresh-it").classList.contains("away")`)
}
