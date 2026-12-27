# Laying out the code

[architecture.md](architecture.md) says who decides what. This page shows one way to arrange the files. It suits a game played in rounds, and most others; the snippets here are short rewrites and were not run as they stand.

## Folders

```
src/
  server/   init.server.luau   starts the services
            DataService        load, save
            ShopService        buy, equip
            RoundService       the match loop
  client/   init.client.luau   starts the screens
            Hud, Panels, Sfx
  shared/   Config             numbers and colours
            Net                all remotes in one place
            Rules/             pure functions: Shop, Round, Profile
tests/      specs for Rules/
```

[Rojo](https://rojo.space/docs) puts these files into the place, so the code lives in ordinary files that you can compare and undo. [`code/starter-place`](../code/starter-place) is a working start.

## Services and start order

A service is a module with an `init` function. One start script calls them **in a written order**: data first, then everything that needs data. Do not let modules start themselves when required: the order then depends on who asked first.

After starting, check the output. A service you forgot to start makes no remotes and the client waits for ever.

## One module for remotes

```lua
-- shared/Net.luau
local Net = {}
local function ensure(className, name, parent)
    if game:GetService("RunService"):IsClient() then
        return parent:WaitForChild(name)
    end
    local found = parent:FindFirstChild(name)
    if found then return found end
    local made = Instance.new(className)
    made.Name, made.Parent = name, parent
    return made
end
function Net.event(name)
    return ensure("RemoteEvent", name, game:GetService("ReplicatedStorage"))
end
return Net
```

Write at the top of that file every remote and what the client may send. It is your map, and your security checklist.

## Telling the screen what happened

For values the screen only needs to **show** (coins, streak, round phase, time the phase ends), set [attributes](https://create.roblox.com/docs/studio/properties#instance-attributes) on the `Player` or on one shared object. The client listens with `GetAttributeChangedSignal`. A late joiner sees the current state at once, with no extra remote.

- Send the **end time** (`workspace:GetServerTimeNow() + 10`), not a countdown.
- A secret (the answer, a hidden value) is not set until it may be seen. Players can read everything that reaches their device.
- For one-off events ("you won"), count up a number attribute or fire a remote.

## Rules apart from Roblox

Put each rule in a module that takes plain tables and returns plain tables: can this player buy it, who won, what does this save look like now. Then a test runs in a second without Studio, and [simulated players](simulated-players.md) can use the same code.

Check a new test by breaking the rule on purpose once. If the test still passes, it guards nothing.

## Saving, the careful version

- A function `reconcile(saved)` starts from fresh defaults and copies over only values of the right type and range. A broken or old save then cannot crash the game.
- Remember per player whether the load **worked**. Save only if it did.
- Where data stores are not available (an unpublished place), keep data in memory and **say so on screen**, so nobody thinks it is saved.
- Save when the player leaves, on [`BindToClose`](https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose), and now and then in between.
- Session locking and versions: [architecture.md](architecture.md#saves) and [`code/saves`](../code/saves). A plain `GetAsync` at join and write at leave has no lock.

## Switches for testing

An AI helper (and you) need to reach states fast: speed up time, give coins, force the next result. Read them from attributes, only when `RunService:IsStudio()` is true.

A command run in Studio's command bar (or by a tool) does not share your modules' tables: a `require` there gives a **fresh copy**. Drive the running game through attributes and remotes instead.

## Luau traps we hit

- A `local function` cannot be called from code written **above** it: there the name is `nil`. Declare it first.
- `pcall(require, module)` that ignores the error makes a missing system look like a quiet one. Always print the error.
