# From an idea to a move in the game

## 1. Write it down first
One line of what the player should feel, then a timing table: time, pose, effect, sound. Ten lines are enough. Check the length: tap reactions under 0.3 s, attacks 0.4–0.8 s, show-off moments 1–2 s (rules of thumb).

## 2. Pick the way
| Way | Best for | Upload | Editing later |
|---|---|---|---|
| **Code** | creatures of odd shapes, many variants, reactions that depend on speed or target | none | change numbers |
| **Animation Editor** | characters with joints, gestures, emotes, exact posing | yes | open, edit, publish again |
| **Generators** | a first draft for a human-shaped rig | yes | polish in the editor |

### By code
See `without-uploads.md` and `anime-moves.md`. Keep poses as data, separate from the code that shows them.

### By the Animation Editor
[Guide](https://create.roblox.com/docs/animation/editor).
1. Get a rig (rig generator, or your own jointed model).
2. Pose the key moments only; choose easing per key. Add in-betweens where it looks wrong.
3. For loops, copy the first pose to the end.
4. Set the priority (Idle < Movement < Action), so an attack is not overridden by idle.
5. Saving keeps it in your place file; **publish** to get an asset id. Publish under the same owner as the game, or it will not play.
6. Play it:
```lua
local animation = Instance.new("Animation")
animation.AnimationId = "rbxassetid://YOUR_ANIMATION_ID"
local track = animator:LoadAnimation(animation)  -- the rig's Animator
track:Play()
```
To time a sound or effect to a pose, add an event marker in the editor and use `track:GetMarkerReachedSignal("Hit")`.

Newer avatar rigs may use `AnimationConstraint` joints instead of `Motor6D`. Do not write scripts that assume one kind.

### By generators
- **Text to animation** (Studio Assistant): describe the motion; 1–30 s; for R15 characters.
- **Video to animation** ([Animation capture](https://create.roblox.com/docs/animation/capture)): record one person, well lit, whole body visible, steady camera, short clip; for R15. Read the page for current length limits and the beta switch.

Treat results as drafts: check feet on the ground, loop point, and length. Neither helps with a six-legged monster; use code there.

## 3. Check it in the game
- Watch from the player's camera distance, on a phone screen.
- With two players: does the other one see it? (Animations on your own character replicate; code-moved parts run on each client, so send "who did which move".)
- Slow it to a quarter speed once and look for feet sliding, parts passing through each other, and jumps between moves.
- Add sound. A move without it feels half as strong.
