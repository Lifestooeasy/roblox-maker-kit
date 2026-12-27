# Moving things by code

No rig, no uploaded animation: each frame a script sets where every part is. Good for pets, monsters, machines and pickups, especially when you have many kinds with different shapes. For human avatars, use real animations (`pipeline.md`).

## The setup
- Parts `Anchored`, no collision. One "root" position for the whole animal; every part is placed **relative** to it.
- Run it on each player's machine (`LocalScript`, `RunService.PreRender`). The server only says where the animal is. It never sees the wiggling.
- Turn a part around its joint, not its middle:
```lua
part.CFrame = body * CFrame.new(hip) * CFrame.Angles(swing, 0, 0) * CFrame.new(0, -legLength / 2, 0)
```

## Walk cycle
One number, `phase`, goes from 0 to 1 per full step cycle. Drive it by **distance walked**, not by time, so feet do not skate:

```
phase = (phase + speed * dt / cycleLength) % 1
swing = A * sin(2π * (phase + offset))         -- leg angle
lift  = max(0, cos(2π * (phase + offset))) * h -- foot up while it swings forward
cycleLength = 4 * legLength * sin(A)           -- for feet on the ground half the time
```
With a positive angle meaning "foot forward" (as in the code above for an animal facing -Z), the foot moves forward while `cos` is positive, so that is when it lifts. A plain sine still slides a little, because the foot does not move at a steady speed on the ground. If that shows, move it straight during the ground half.

Offsets for four legs (FL = front left):

| Gait | FL | FR | BL | BR | Looks like |
|---|---|---|---|---|---|
| Walk | 0 | 0.5 | 0.25 | 0.75 | one foot at a time |
| Trot | 0 | 0.5 | 0.5 | 0 | diagonal pairs |
| Bound | 0 | 0.1 | 0.5 | 0.6 | front pair, then back pair |

Two legs: offsets 0 and 0.5; arms swing opposite to the leg on their side. Add body bounce `b * |sin(2π * phase)|` and a slight nod of the head a moment later (`phase - 0.1`). Blend to standing by multiplying all swings by `min(1, speed / walkSpeed)`.

## Hop
For height `H` (studs) and `u` from 0 to 1 through the air:
```
y = 4 * H * u * (1 - u)
airtime = sqrt(8 * H / g)        -- g = workspace.Gravity (196.2 by default) makes it match real falls
```
A hop is four steps: **crouch** (squash, ~0.1 s), **up** (stretch), **air** (normal at the top), **land** (squash ~0.05 s, small overshoot, back by ~0.3 s).

## Squash and stretch
Keep the volume, or it looks like shrinking:
```
tall  = s                  -- s > 1 stretch, s < 1 squash
wide  = 1 / sqrt(s)        -- both sideways directions
```
Scale each part's `Size` **and** its offset from the ground point, so feet stay down. Always scale from the original size, never from last frame's.

Breathing is the same thing, tiny: `s = 1 + 0.03 * sin(2π * t / 3)`.

## Look at something
```lua
local to = neck:PointToObjectSpace(target)
local yaw = math.atan2(-to.X, -to.Z)
local pitch = math.atan2(to.Y, math.sqrt(to.X ^ 2 + to.Z ^ 2))
yaw, pitch = math.clamp(yaw, -1.2, 1.2), math.clamp(pitch, -0.6, 0.6)
local k = 1 - math.exp(-8 * dt)        -- smooth, same speed at any frame rate
headYaw += (yaw - headYaw) * k
headPitch += (pitch - headPitch) * k
head.CFrame = neck * CFrame.fromOrientation(headPitch, headYaw, 0) * headOffset
```
Look away again when the target is behind: a head stuck at its limit looks broken.

## Ears and tails that follow late
Give the tip a spring. It lags, swings past and settles:
```
v += ((want - at) * w² + (wantSpeed - v) * 2 * z * w) * h
at += v * h
```
`w` is how brisk (8 lazy, 20 snappy), `z` how quickly it calms (0.3 to 0.5 keeps a bounce). Step with `h` of at most 0.01 s (split a long frame), or a slow phone makes it explode. If the root jumps far in one frame (teleport), reset the spring.

## Small things that make it alive
- Blink every 2–5 s for ~0.1 s, at random times.
- Give each animal its own starting phase, or a crowd moves as one.
- Idle: breathing, a tail wag, now and then a look around or an ear flick.
- Keep each animal's numbers (leg length, bounce, how floppy) in one table. That is its character.

## Speed
Animate only animals near the camera; update far ones every few frames. For many parts, move them in one call with `workspace:BulkMoveTo`.
