# hello

A Roblox game, written in [Blood](https://github.com/anomalyco/blood) with [Roblox Transfusion](https://github.com/StephenSHorton/roblox-transfusion).
Its README says what a computer needs. The first command fetches the rest.

| | |
|---|---|
| after an edit | `blood run -- check`, then `blood run -- quick "words"`: the tests with these words in their name |
| before a commit | `blood run -- test`: all tests, as the Luau that Roblox gets |
| into Roblox | `blood run -- build`, then [gate](https://github.com/StephenSHorton/gate), from `games/hello` |
| a newer framework | `blood run -- take` |
| a tool of others | `blood run -- take doors ADDRESS v0.1.0`; later `take doors` for a newer one, `drop doors` to be rid of it |

| Folder | What it is |
|---|---|
| `games/hello/` | the game |
| `lib/` | what came from other repos, and may be changed here; `lib/from.txt` says where it came from. `lib/GUIDE.md` is how a game is written |
