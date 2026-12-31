# tour: a guide who shows a new player the way

A small figure jumps in beside the button he means, says one short line and stays until it is done. In the world he runs ahead, looks back, waits and waves. After the last step he says goodbye and is gone. For anyone whose new players stand there and do not know what to do.

You write **data**: a list of steps. The kit does the rest: finds a free place on every screen, keeps off your buttons, waits while a page is open, helps a little more the longer somebody is stuck, thanks them, lets the coins fly.

## Your first tour in 20 lines
1. Put `src` into ReplicatedStorage as a folder `tour` (in Rojo: `"tour": { "$path": "../tour/src" }`).
2. In a LocalScript in StarterPlayerScripts:

```lua
local Stage = require(game:GetService("ReplicatedStorage"):WaitForChild("tour"):WaitForChild("Stage"))
local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local screen = Instance.new("ScreenGui")
screen.ResetOnSpawn, screen.Parent = false, gui
local button = Instance.new("TextButton")
button.Text, button.TextSize, button.Size, button.Position = "Play", 24, UDim2.fromOffset(150, 60), UDim2.new(0.5, -75, 1, -90)
button.Parent = screen
local pressed = false
button.Activated:Connect(function() pressed = true end)

local steps = {
	{ id = "hello", say = "Hi! Nice to {see} you!", shows = 4 },
	{ id = "play", say = "Press the {button}!", goal = { words = "Press Play" }, at = function() return { ui = button } end,
		done = function() return pressed end, thanks = { words = "Nice!" } },
	{ id = "bye", say = "Have {fun}!", shows = 4 },
}
Stage.new({ steps = steps, host = { taken = function() return { button } end } })
```

No picture is needed: a round stand-in is drawn by code.

**Or look first:** `rojo build example.project.json -o example.rbxl`, open it and press Play: one island, four steps (hello, walk to a flag, press a button, goodbye). In `example/Example.client.luau` one word changes the kind of guide.

## Two kinds of guide

| Kind | What you hand in | Good for |
|---|---|---|
| **Painted** | `figure = { name, cell, row, sheets, motions }`: sheets of square cells, seen from the front or looking to the right, feet on one line | a mascot; cheapest for the device |
| **A 3D body** | `figure = { name, wide, body = { high, view, model } }`: you make the model and pose it, the kit says when, where and which way (`Body.luau`, `example/Guides.luau`) | games that have such a figure already |

Painted, the shortest that works (the other motions, `talk look wave cheer shock sign sit`, fall back to `idle` and are moved by the kit):
```lua
{ name = "Dot", cell = 256, row = 4, sheets = { a = "rbxassetid://YOUR_PICTURE_ID" }, motions = {
	idle = { sheet = "a", cells = { 0, 1 }, rate = 2 }, run = { sheet = "a", cells = { 4, 5, 6, 7 }, rate = 12 } } }
```
More: `spin = 540, centre = { 0.5, 0.7 }` in a motion: he turns while it plays (a ball that rolls in). `manner = { come = "rise", go = "sink", run = "slide", stuck = { "trip" } }`: his own way to arrive, leave, run and be bored.

## Ten rules it keeps, learned in several games
1. **A small guide.** At most 28 % of the screen, also when the camera is close. A large one is in the way of the game.
2. **No pointing hand, no arrow.** He stands beside the thing and looks at it; the thing glows.
3. **Few words.** At most 8 in a line, one of them in colour. A check fails otherwise (`Wording.wrong`).
4. **One thing at a time, one voice.** No card with the same words beside his bubble.
5. **He suggests, he never forces.** Nothing of the tour takes a tap. More below.
6. **Never over what is needed.** You name the places that are taken; if none is free, he stays away and only the glow is left.
7. **Never ask for what is not there yet.** A step waits for its `ready`; a button can stay away until its step (`opens`).
8. **Help grows slowly.** He hops, says it in other words, puts marks on the ground, offers "Show me". Whoever is on the way gets none of it.
9. **What they did by themselves counts.** A step that is done early is skipped.
10. **He leaves, and comes back only for something new.** Goodbye after the last step; later `stage:news(...)`, rarely. Whoever turns tips off never sees him.

What to say and when: [tutorial lines](../../dialogue/tutorial-lines.md), [the first ten minutes](../../design/first-ten-minutes.md).

## A step

| Field | What |
|---|---|
| `id`, `funnel` | its name, never changed again (it is in the save); its number, for your own analytics |
| `say`, `again` | the line, one word in `{braces}` gets the colour; other lines for whoever is stuck |
| `lines` | `{ name = words }` for a step whose place changes; `at()` then also gives `line = name` |
| `goal` | `{ words, picture?, count? = () -> (have, of) }`: the small tag that stays, 1 to 4 words |
| `at` | `() -> { ui = GuiObject }` or `() -> { world = Vector3, Part, Model or function }`. Also `shine` (something else glows, `false`: nothing), `way = { Vector3 }` (he keeps to this line, not through walls), `stand = "on"`, `chase = true` (it moves: he stays behind it) |
| `lead` | `"run"`, `"beside"`, `"home"`; left out: as `at` says |
| `ready`, `done` | `() -> boolean`. `shows = seconds` in place of `done`: hello and goodbye |
| `act`, `holds`, `picture`, `mark`, `big` | motions `{ say, wait, stuck, done, run }`; a picture on his sign; one in the bubble; `"!"` over his head; seconds he first stands there for a great moment |
| `opens` | names of buttons that appear with this step: `stage:door("build", button)` |
| `thanks` | `{ words?, coins?, burst? = "big" or false }` |
| `help`, `trail`, `glow` | seconds `{ hop = 8, again = 15, trail = 10, show = 30 }`; marks on the ground at once; `false`: you light the place yourself |
| `still` | `() -> boolean`: false for 1.5 s: what he speaks of is gone, he drops it |
| `core` | `true`: this is what the game IS. One or two steps, no more: only here the screen goes grey but for the button |
| `urgent`, `wish`, `patience` | before all others; only after all others, in turns; seconds until it steps aside |

## He suggests, he never forces
A guide who locks the screen until the right button is pressed loses people: they came to play, and some know better than he does. So:
- **The grey is only painted.** Whoever presses something else gets it at once. The grey fades and does not come back for that step; the ring round the button stays.
- **Grey only where a step says `core = true`**, and only if you switch it on: `look = { spotlight = 1 }` (1, 2, 3: three ways to draw it). All other steps have the ring and one short line.
- **He goes by himself.** A step nobody follows is put aside after 12 seconds, one of the core after 40. It comes once more, 60 seconds later, then not again in this visit. Other times: `Stage.new({ times = { says = 12, drop = 40, back = 60, most = 2 } })`.
- **Any way counts.** Let `done` ask what has happened, never which button was pressed. It is asked while he is away, too.
- **On a page they opened themselves he is quiet:** let `host.busy()` say true there. Never make a step that points at Back or Exit.
- What a dot, a number or a price on the screen can say needs no step.

Try it with somebody who does NOT obey: press everything but what he means. Nothing may be stuck.

## Host: what the kit asks your game
All of it is optional; `Host.luau` has the whole list. The ones a real game wants:

| Function | What |
|---|---|
| `saved()`, `finish(id)` | what is done already, `{ [id] = true }`; tell the server that it is done now |
| `taken()` | every button and card he may not cover |
| `busy()` | a page or a film is on: he waits |
| `through()` | every finger belongs to the game (a race): taps go through him, his words and the card |
| `page()` | which page is open: when it changes under him he is gone at once |
| `apart()` | rectangles of buttons that hang in the world |
| `bare()` | the screen may not go grey now (a round runs, something is being bought) |
| `purse()`, `picture(name)`, `play(sound)`, `log(id, what, seconds)` | where coins fly; pictures; sounds; `"seen" "done" "stuck" "skipped"` for your analytics |

**Look:** `Look.DEFAULT` has every colour, size and place; hand in only what differs (`look = { accent = ... }`). `read = function(words) return translated end` for other languages, `crowded = "hide"` if the goal card should rather stay away than look for another place.

**The server pays.** `Ledger.new(steps, saved, proof?)`; when the client says that a step is done, `book:finish(id)` answers once how many coins it is worth. Give `proof` for every step the server can see by itself: the client can say anything.

## While it runs
`stage:news({ say, at?, asked? })` something new, after the last step · `stage:again()` · `stage:moment("cheer", "Whoa!")` he takes part · `stage:hush()` they want something else · `stage:pause(on)` · `stage:destroy()` · `stage.tour:isOpen(name)`

**To look at one step:** `Rehearse.listen(stage)` once; then in a playtest, in the command bar of the client: `game.Players.LocalPlayer.PlayerGui.TourRehearse:Fire("flag")`. Nothing is saved or paid.

## Files

| File | What it is |
|---|---|
| `Stage.luau` | **begin here**, the only one a game calls. `Cast`, `Host`, `Layers` belong to it |
| `Rehearse.luau` | plays one step by itself |
| `Tour`, `Ledger`, `Wording` | which step is next and which help is due; what is paid, once; the words |
| `Actor` + `Seat`, `Walker` + `Lead` | the guide on the screen and in the world |
| `Sprite`, `Puppet`, `Figure`, `Body`, `Bubble` | how he is drawn: pictures, the stand-in, a 3D body; his bubble |
| `Places`, `Motion`, `Way`, `Ground` | sums: a free place, hops and squash, when he runs and waits, the floor |
| `Beam` + `Spotlight` | the grey round one button: when it is there (sums), and how it is drawn |
| `Glow`, `Trail`, `Goal`, `Show`, `Doors`, `Thanks`, `Look` | what is around him, and how all of it looks |
| `../tour.spec.luau`, `../example`, `../example.project.json` | the tests, each rule also with one broken input; the example place |

## Traps
- **Return the same object from `at` each time**, not a new one: he thinks the place has changed otherwise.
- **`taken` is the difference between good and annoying.** Name everything that can be tapped or has to be read. Roblox's jump button is added by itself.
- **`through` for games where one taps fast.** Else a finger that comes down on him is lost to the game.
- A step may ask only for what is on the screen or can be reached. Play the whole list once from an empty save after every change of your menus.
- `ResetOnSpawn = false` for your own ScreenGuis, else the button he stands at is a dead one after the first fall.
- A 3D body costs more than pictures. It is made when he comes and destroyed 12 seconds after he has gone; keep it below a few thousand triangles.
- Tested in a terminal (`lune run tests/run tour` from `code/`), and used in games. **This example has not been tried in Studio yet.**
