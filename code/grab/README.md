# Grab: pick somebody up, carry, throw, let them land

With a finger or the mouse. They dangle and kick, fly, bounce, lie there a moment and get up. Nobody is ever hurt. Other players see it, for very few messages.

| File | What it is |
|---|---|
| `src/Toss.luau` | The numbers: pendulum under the finger, throw, bounces, getting up. No Roblox |
| `src/Flail.luau` | How it looks: the body's CFrame, the swing of arms and legs |
| `src/Finger.luau` | Tap, lift, drag, let go, for finger and mouse; the camera holds still meanwhile |
| `src/Share.luau` | The messages for other players, their check and their rate limit |
| `example.client.luau`, `example.server.luau` | Eight figures to throw about in the starter place |
| `grab.spec.luau` | The tests: `lune run tests/run grab` from `code/` |

## Try it
In the starter place: the files of `src` as ModuleScripts in a Folder `Grab` in ReplicatedStorage, `example.server.luau` as a Script, `example.client.luau` as a LocalScript in StarterPlayerScripts. Play; for the sharing, start two players from the Test tab.

## How
- **No physics engine.** Parts are anchored; the flight is a few sums. The same start gives the same flight everywhere, so a throw is **one** message.
- **The dangle** is a damped spring: the feet lag a little behind the finger. The speed of the throw is the smoothed speed of the last moments, not of one frame.
- **Lift on pull or rest**, not on press: then a tap still is a tap.
- **What they land on** is your `floor(x, z) -> height, kind`: ground, water, a roof. Splash, sit down or take a ride from there.
- **With [crowds](../crowds/README.md):** on lift call `crowd:lift(p)`, each frame set `p.pose = Flail.body(body, os.clock())` and `crowd:carry(p, body.x, body.z)`; on `"up"` set `p.pose = nil` and call `crowd:drop(p)`.

## Traps
- **It is a show.** The one who throws decides where somebody lands. Never give coins or items for a landing unless the server works it out itself.
- Relay only after `Share.check` and the rate limit. An exploiter can send anything.
- Two players may grab the same figure at once; here the last message wins. If that matters, let the server note who holds whom.
- The default camera is set to Scriptable while somebody hangs. If your game has its own camera, stop it there instead.
- Tested in a terminal. **Not tried in Studio in this form**: try it on a phone before you publish.
