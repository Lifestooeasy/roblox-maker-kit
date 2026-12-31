# Streets: a net of streets from a list of points, and cars on it

Give lists of points. You get crossings and round bends, where the crosswalks and lamps go, and cars that keep right, keep their distance, give way and stop for you.

| File | What it is |
|---|---|
| `src/Net.luau` | Points to nodes and segments, streets that cross are joined; round corners, a ring; crosswalks and lamp spots |
| `src/Traffic.luau` | The cars. No Roblox: they are a CFrame's worth of numbers |
| `example.client.luau` | A small town in the starter place |
| `streets.spec.luau` | The tests: `lune run tests/run streets` from `code/` |

## How
- **One list of points per street.** Where two cross or one ends on another, a node is made. 1 arm is an end, 2 a bend, 3 or more a crossing.
- **Round corners:** `Net.new(streets, { wide = 10, round = 20 })`. The bend begins 20 studs before the corner (less where the street is short), and the cars drive the same curve. Draw `Net.length` as one straight piece and `Net.bend` as short ones.
- **A ring:** `Net.ring(5, 130)` is one street round a place, five sides, 130 studs from the middle to each side. A list of points whose last is its first closes in the same way. A ring has no dead ends: whoever follows the road comes past everything, and cars never have to turn round.
- **Give way without lights:** a car asks for a crossing a little before the line. One at a time.
- **Do not block the box:** it gets the crossing only if there is room on the way out. Without this rule the queues bite their own tails and the whole town stands still.
- **Turning** is a curve from one lane to the next, so nothing snaps.
- **For people on foot** the [crowds](../crowds/README.md) have their own graph (`Ways`): give it the same points for pavements and `kind = "crossing"` ways at `Net.walks`, and pass `blocked` so that cars stop for them.

## Traps
- A segment between two nodes should be at least 1.5 times the road's width, or there is no room for the curves. A round bend takes up to 0.45 of the shorter of its two streets.
- Cars are spread one every 18 studs at most. Far fewer than that looks and runs best: a full net will stand.
- Streets that run on top of each other are not merged.
- Each device runs its own cars; two players see them in different places. If a car can carry somebody or score, run `Traffic` on the server.
- `lamps` does not know your buildings. Skip spots that fall on a drive.
- Tested in a terminal. **Not tried in Studio in this form.**
