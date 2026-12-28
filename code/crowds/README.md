# Crowds: a park full of little people

Little guests who walk about, get hungry, stand in line, complain and cheer. They are cheap enough for a phone, and they tell the player what to build next. Why it is made this way: [living crowds](../../design/living-crowds.md).

| File | What it is |
|---|---|
| `src/Crowd.luau` | The thinking. Plain Luau: runs in a terminal, on a server or on a device. The same seed gives the same crowd |
| `src/Ways.luau` | The ways: points and edges of any shape, each with a length and a kind; one-way lanes too, so cars can use the same graph |
| `src/Walkers.luau` | The drawing on the player's own device: one or two parts each, moved with one call |
| `src/Bubble.luau` | One bubble for all: name, mood, wants, last thought |
| `src/People.luau` | Names, colours and lines. Change these first |
| `src/Seats.luau` | Finds where to sit on a bench or a roof, by measuring its triangles |
| `src/Thoughts.luau` | A few small bubbles over those near you, so the crowd seems to think |
| `life.example.client.luau` | A street in Roblox: benches, a roof, bubbles, tap to call them, F to scare them |
| `life.spec.luau` | The tests of sitting, reacting, seats and bubbles |
| `example.luau` | A park in the terminal: `lune run crowds/example` |
| `example.client.luau` | A park in Roblox: tap, lift, drop, build |
| `measure.luau` | What one person costs: `lune run crowds/measure` |
| `crowds.spec.luau` | The tests: `lune run tests/run crowds`. Run all of these from `code/` |

## Begin
1. In Studio, put a LocalScript with `example.client.luau` into StarterPlayerScripts, and beside it a Folder `Crowds` with the five files of `src` as ModuleScripts. Press Play.
2. Then your own world:

```lua
local ways = Ways.new()
ways:path({ { 0, 0 }, { 40, 0 }, { 70, 20 } }, { kind = "pavement", wide = 4 })   -- any shape; ends that touch another way are joined to it
local crowd = Crowd.new({ seed = 1, ways = ways, wants = { food = 80, fun = 50, rest = 120 } }) -- seconds until they want it badly
local x, z = Ways.door(20, 8, 0, 6)                     -- a building at 20, 8, not turned, 6 deep: where its door is
crowd:place({ id = "snacks", name = "Snack Bar", x = x, z = z, gives = { food = 1 }, inside = true, seats = 5, price = 3, says = { "I love this donut!" } })
crowd:join()

local walkers = Walkers.new({ crowd = crowd, parent = workspace, most = Walkers.most() })
RunService.RenderStepped:Connect(function(dt)
	crowd:step(dt)
	walkers:frame(dt, workspace.CurrentCamera)
end)
```

## The ways
| You want | Call |
|---|---|
| a street, a path, a crossing | `road = ways:path({ { x, z }, ... }, { kind = "crossing", wide = 4 })` |
| a lane for cars | `{ kind = "lane", one = true }`: only in the direction of the points |
| a grid | `Ways.grid(6, 6, 12)`: one of many shapes |
| a road goes | `ways:cut(road)`. Whoever walks on it, and every door on it, finds the nearest way by itself |
| what a building would cover | `ways:under(x, z, turn, wide, deep)`: the roads below it |
| who may walk where | `kinds = { pavement = 1, path = 1, crossing = 1.5 }` in `Crowd.new`: the cost of a stud. A kind that is not named is not used |
| wait at the crossing | `gate = function(edge, person) return not carIsComing end` |
| the way for a car | `router = Ways.router(ways, { lane = 1 })`, then `router:step(from, to)` is the next edge |

Buildings may have any size and turn. Only the door counts: it is joined to the nearest way within 20 studs (`reach`). If there is none, people say "No path leads to the Snack Bar!".

## What you can do with them
| You want | Call |
|---|---|
| who is under the finger | `walkers:hit(camera:ScreenPointToRay(x, y), walkers:finger(camera, 22))` |
| the bubble | `bubble:show(person)`, and `bubble:frame(walkers)` every frame |
| lift, carry, put down | `crowd:lift(p)`, `crowd:carry(p, x, z)`, `crowd:drop(p)`. Next to a place they go in; if they wanted it, they say thanks |
| everybody cheers | `crowd:celebrate(x, z, 30, place)` |
| the camera follows one | `camera.CFrame = walkers:follow(p, camera.CFrame, dt)` with a Scriptable camera |
| what is missing | `crowd:report()`: the first row that begins with `no:` is what to build next |
| a building moves or turns | `crowd:place(...)` with the same `id`; `crowd:remove(id)` when it goes |
| how many are in there | `crowd:inside(id)` |
| another map | `crowd:use(ways)` |
| bodies of your own | `make`, `look` and `paint` in `Walkers.new`; one mesh a person is cheapest |
| to hear of everything | `tell = function(what, person, more)`: `said`, `paid`, `used`, `gone` |

## More life
| You want | How |
|---|---|
| seats on a shape | `Seats.find(triangles, { lowest = 0.8, highest = 1.6 })` for a bench, `{ lowest = 4 }` for a roof. Do it once for each shape, then `Seats.at(seat, x, z, turn)` for each copy |
| somebody sits | `crowd:sit(person, x, z, y, seconds, yaw)`; they get up by themselves. Who sits where is your list: note when a seat is free again |
| something happens | `crowd:react(x, z, radius, "look" / "come" / "flee", reason)`. `reason` is a key of the lines |
| thoughts without tapping | `Thoughts.new(...)`, `frame` every frame. Four bubbles, only near the camera, only for what was said a moment ago |
| visiting a building | that is `crowd:place` with `inside = true`, above |

## How hundreds stay cheap
1. **Thinking** is spread: each person once a second, a few in each frame.
2. **Walking** costs nothing between two points: the step is written down once and read when drawn.
3. **Bodies** only for the nearest `most`. The others are numbers. `#crowd.people` is the truth, the bodies are a window on it.
4. **Far ones** move every second or fourth frame, and with `simple = 90` they are only their first part (give a body its torso first).
5. **One call** moves all parts (`workspace:BulkMoveTo`). No Humanoid, no physics, no collision, no script for each.
6. Seats and other measuring is done once for a shape, not for each copy.

`lune run crowds/measure` tells what one person costs on your computer; a phone is several times slower.

## Traps
- `react` and `sit` move people in a straight line, also through a wall. Keep the radius small, or call them only for places in the open.
- Seats come from triangles seen from above. A thin rail or a ball gives none, which is right; a wide flat table gives seats although nobody should sit on it. Choose the heights.
- The new parts (`sit`, `react`, `Seats`, `Thoughts`, `simple`) are tested in a terminal. They have not been tried in Studio in this form.
- **This is a show on one device.** Each player sees other people, and a player can change what runs on their device. Never pay out coins for what this crowd does. If guests are to earn money, run `Crowd` on the server without `Walkers`, or count the income by a rule of its own.
- `Walkers` needs a part's front at -Z. A mesh that looks the other way is turned with `at` in its limb.
- Two ways that only cross are not joined. Give both a point where they meet.
- Finding the nearest way looks at every edge. That is fine for a door now and then, not for every frame.
- The budget shrinks by itself on a slow device. Do not count bodies to know how many people there are: `#crowd.people`.
- Tested in a terminal with a stand-in for Roblox, not yet on a real phone. Measure on yours.
