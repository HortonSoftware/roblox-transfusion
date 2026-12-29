import type { Page } from "../look"

export default async (p: Page) => {
  await p.until(`document.querySelector(".x-thing .model canvas").width > 100`)
  await p.picture("", "#thing")
}
