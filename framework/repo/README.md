# hello

A Roblox game, written in [Blood](https://github.com/anomalyco/blood) with [Roblox Transfusion](https://github.com/HortonSoftware/roblox-transfusion).
It needs git, and Windows or a Mac with Apple's chip. Once for a computer, on Windows in PowerShell:

```
irm https://hortonsoftware.github.io/roblox-transfusion/install.ps1 | iex
```

On a Mac in Terminal:

```
curl -fsSL https://hortonsoftware.github.io/roblox-transfusion/install.sh | sh
```

Then, in this folder, `transfusion quick` plays the tests. The first command fetches the rest.

| | |
|---|---|
| after an edit | `transfusion check`, then `transfusion quick "words"`: the tests with these words in their name |
| before a commit | `transfusion test`: all tests, as the Luau that Roblox gets |
| into Roblox | `transfusion build`, then [gate](https://github.com/HortonSoftware/gate), from `games/hello` |
| a newer framework | `transfusion take` |
| a tool of others | `transfusion take doors ADDRESS v0.1.0`; later `take doors` for a newer one, `drop doors` to be rid of it |

With Blood and Clang of your own, `blood run -- quick` does the same as `transfusion quick`, and so with every command.

| Folder | What it is |
|---|---|
| `games/hello/` | the game |
| `lib/` | what came from other repos, and may be changed here; `lib/from.txt` says where it came from. `lib/GUIDE.md` is how a game is written |
