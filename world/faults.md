# World faults

The things players notice and you stop seeing. Look for them after every big change.

| You see | Likely cause |
|---|---|
| Two colours flickering on one surface when you move | **Z-fighting**: two faces in the same place |
| Thin bright lines between pieces | **Seam**: pieces that only just meet |
| A hole, or sky through the ground | A gap, or a mesh with no back or bottom |
| Invisible wall | A hidden or see-through part that still collides |
| Big things turn see-through or the camera jumps | Camera occlusion (something between camera and player) |

## Flicker (z-fighting)

- **Never let two faces lie in exactly the same plane.** A rug on a floor, two overlapping slabs, trim flush with a wall.
- Best fix: sink the top piece **into** the lower one, so only one face shows where they meet.
- Or lift the thin layer a little: start at 0.05 studs. The farther the player sees it from, the more it needs ([Roblox tip](https://create.roblox.com/docs/workspace/streaming/slim#troubleshooting), [forum](https://devforum.roblox.com/t/preventing-z-fighting-of-textures-and-parts-on-top-of-the-texture/347111)). No official number covers every distance.
- Build near the middle of the world (0, 0, 0). Far away, flicker and seams get worse.
- Flicker on a **see-through** part is a different thing: draw order. Moving it apart does not help ([forum](https://devforum.roblox.com/t/textures-and-decals-z-fight-despite-being-several-studs-apart/2995155)).

## Seams and holes

- Make pieces **overlap**: give each a lip that runs under its neighbour (try 0.25 to 0.5 studs, a guess to check by looking). Roblox staff suggest overlap for [split meshes](https://devforum.roblox.com/t/gaps-on-mesh-deformed-model-when-over-a-specific-stud-count-on-the-z-axis/3438026).
- A mesh should be closed ("watertight": no open edges). See [upload rules](../modeling/upload-rules.md) and the [mesh checker](../modeling/tools/README.md).
- A plain dark part under the pieces makes a small crack show earth instead of sky (our habit).
- Look **straight down** from high above: holes show as sky.

## Invisible walls and blocked paths

- Decorations should have `CanCollide` off. Give big things one simple collision part instead.
- Walk every path yourself, on every bridge and stair. A character is about 2 studs wide and 5 tall, so check that room is free.
- A step higher than about 2 studs stops a walking player. Use a ramp.

## Camera

- The default, `DevCameraOcclusionMode = Zoom`, moves the camera closer and hides nothing ([docs](https://create.roblox.com/docs/workspace/camera#occlusion-mode)). Keep it unless you have a reason.
- `Invisicam` makes blocking parts partly see-through. A whole hill or house fading looks broken.

## How to find them

1. **Script:** [find_faults.luau](find_faults.luau) lists flicker pairs and floating parts. It only checks block parts, and it was tested on a small made-up scene outside Studio, not on a real place.
2. **Move the camera.** Flicker often hides while you stand still. Orbit slowly, near and far.
3. **Video:** record the screen while the camera moves a tiny bit from a fixed spot. Pixels that jump between two colours are suspects. We had a script compare frames; it is more work than it sounds.
4. **Play on a phone.** Far things and weak devices show different faults.

Give every checker one scene that is broken on purpose. A checker that never complains may be checking nothing.
