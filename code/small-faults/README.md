# small-faults: four things nearly every new game gets wrong

Each file stands alone. Its first lines say how to use it.

| File | Side | The fault | What it does |
|---|---|---|---|
| `src/StickRoom.luau` | device | a black field over the left of a phone with the first touch | hides the field, the thumbstick stays |
| `src/KeepScreens.luau` | device | after a fall all screens are gone | they stay |
| `src/Presence.luau` | server | the round starts while somebody still loads or sees an ad | waits until they are here |
| `src/Rests.luau` | device | the same sound ten times in a second | says how loud, or not now |

```lua
local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
KeepScreens.start(gui)
StickRoom.watch(gui)
```

**Traps**
- Let your character really die once in Studio before you publish. No test in a terminal shows what a fall does to the screens.
- `Presence`: give every wait an end. Somebody whose game never finishes loading must not hold up the others. [Docs](https://create.roblox.com/docs/reference/engine/classes/Player)
- `Rests` only counts. The sounds themselves: `Sounds.luau` in [game-basics](../game-basics/README.md).

`StickRoom` and the setting in `KeepScreens` run in our games. `Presence` is written from Roblox's pages: **neither tested in the terminal nor tried in Studio**. The rest is tested in the terminal only.
