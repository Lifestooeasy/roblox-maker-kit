# Rides: on or in something that moves

A bus, a ferry, a platform, a balloon: it drives round with stops, residents sit on it, and the player can hop on, walk about and ride along.

| File | What it is |
|---|---|
| `src/Route.luau` | Where the thing is at any time: a loop of points, stops, soft start and braking; and a hop for getting on. No Roblox |
| `src/Carry.luau` | Takes the player's character along with an anchored deck |
| `example.client.luau` | A bus with two guests in the starter place |
| `rides.spec.luau` | The tests: `lune run tests/run rides` from `code/` |

## How
- **Position is a function of time.** Feed `Route.at` with `workspace:GetServerTimeNow()` and every device shows the bus in the same place. No remote, no lag, nothing to save.
- **Each device moves its own copy** of the parts, anchored, so the movement is smooth.
- **Riders that are not players** need no physics: `their CFrame = deck.CFrame * where they sit`. With [crowds](../crowds/README.md), set `p.pose` to that while they ride and `nil` when they get off.
- **The player** is different: Roblox does not carry a character on an anchored part that is moved by CFrame. `Carry` adds the deck's move to the character each frame.
- A short ride scene (a hop on, off it goes, a hop off) works the same way: one function `pose(t)` that sets everything for the second `t`. Then it can be skipped by setting `t` to the end.

## Traps
- The server does not see the bus where players do unless it runs the same sum. If the server must know who is aboard, let it call `Route.at` itself; never take the device's word for a reward.
- Fast turns throw no one off, but a jump higher than `Carry.HIGH` leaves the rider behind.
- A wall on a moving deck pushes the character about when it moves into them. Keep decks open, or seat riders.
- With Roblox's Server Authority setting the server owns characters: use constraints and real physics there instead of `Carry`.
- Tested in a terminal. **Not tried in Studio in this form.**
