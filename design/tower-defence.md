# Building a tower defence game, in what order

Enemies walk a path; you place towers; waves get harder. This is a suggested order with general lessons. Treat numbers as starting guesses.

| # | Build | Done when |
|---|---|---|
| 1 | **One path** as a list of points, one enemy walking it, lives that go down | an enemy reaching the end costs a life |
| 2 | **One tower** that finds a target and shoots | it kills that enemy |
| 3 | **Placing towers** on fixed spots, for gold | you cannot place off a spot, or without the money |
| 4 | **Waves** from a table, with win and lose | a whole match plays from start to end |
| 5 | Upgrade and sell | gold has two uses |
| 6 | 3–4 towers and 3–4 enemies that answer each other | one tower type alone does not win |
| 7 | Wave preview and "call next wave early" for bonus gold | the pause between waves is a decision |
| 8 | Saving progress, a second map | |
| 9 | Co-op, more modes, events | |

Fixed spots are far easier than free placing. Start with them.

## Structure that saves you work
- **Server decides everything**: where enemies are, damage, gold. The device draws and asks to build.
- Store an enemy as **one number, the distance along the path**, plus health. The position follows from the number. No physics, no Humanoid per enemy. (Our suggestion; see `../performance/networking.md` for sending it.)
- Towers, enemies, waves and maps are **tables of data**, not code.
- Use **your own match clock** for cooldowns and timers, not `os.clock()`, or a 2× speed button and pausing break them.
- A table sent through a [RemoteEvent](https://create.roblox.com/docs/scripting/events/remote) can change its keys: keyed by user id, send the keys as text (`tostring(userId)`).

## Waves
- Show a new enemy alone and few first, then mix it in.
- Give each wave one question: many weak, one tough, fast ones, flyers.
- Alternate hard and calm waves. Put a boss last.
- Announce what is coming, so losing feels like your own choice.

## Gold
- Too much at the start and the match is won before it begins: the first towers pay for the rest.
- Decide how much comes from kills and how much from clearing a wave. A tiny wave bonus is not noticed.
- Simulate it before you tune by hand: a short script that plays the waves with a few simple buying habits (`economy.md`).

## Traps
- Many enemies late in a match cause lag: reuse enemy models, limit effects, test your **longest** wave on a phone.
- Check placement on the server: spot free, price paid, tower unlocked. Then try to break it.
- Path bends and places where two paths meet give towers a reason to stand somewhere special. A straight line does not.
- With co-op, scale enemy health or number with the number of players, and decide who owns which gold.
