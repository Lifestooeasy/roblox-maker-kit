# Find the slow thing in 15 minutes

Do not mend what you have not measured. "Too many triangles" is often the wrong guess.

## The 15 minutes
| Minutes | Do | Look for |
|---|---|---|
| 0–3 | Play on the slow device. Note **when** it is slow: join, one place, or ever more with time | which row of the table below |
| 3–5 | Performance stats (Ctrl+Alt+F7, Mac ⌘⌥F7) | frame time, CPU or GPU the larger, memory, network |
| 5–10 | [MicroProfiler](https://create.roblox.com/docs/studio/microprofiler) (Ctrl+F6, Mac ⌘F6), pause on a tall bar (Ctrl+P, Mac ⌘P) | the widest child label |
| 10–12 | Developer Console (F9): Memory and Scripts | what is large or grows |
| 12–15 | Turn **one** suspect off and measure again | the number moves, or your guess was wrong |

On a phone: turn on the MicroProfiler in the settings menu, then open the address it shows from a computer on the same network.

Label your own code so it shows by name:

```lua
debug.profilebegin("Creatures")
updateCreatures(dt)
debug.profileend()
```

MicroProfiler frame colours: orange means worker jobs (scripts, physics, animation) took longer; blue means the render thread did; red means the GPU was waited on.

## Symptom, likely cause, mend
| Symptom | Likely cause | Mend |
|---|---|---|
| One long freeze at join | one big calculation or build at start | spread over frames, or let the server do it once |
| Long join | everything sent at once; large `ReplicatedStorage`; big preload | streaming; keep it lean |
| Stutter when something appears | many models made in one frame | one a frame, clone from a template |
| Always slow, CPU high | loops every frame over many things | do less often, skip the far ones |
| Slow only in one place, GPU high | too much in view, shadows, stacked transparency, particles | far versions, `CastShadow` off on small things, fewer emitters |
| Many draw calls | many different meshes and textures | reuse the same ids; merge; SLIM |
| Slower the longer you play | a leak | [memory-and-leaks.md](memory-and-leaks.md) |
| Phone closes the game | out of memory | streaming, smaller textures, fewer copies |
| Physics labels wide | loose parts, precise collisions | anchor; `CanCollide`, `CanTouch`, `CanQuery` off; `Box` collision |
| Actions feel late, picture smooth | network or a busy server | send less; check server heartbeat |

## Traps when measuring
- A Studio window that is not in front is slowed down: we saw 66 to 280 ms frames from that alone (measured). Keep it in front.
- A frame cap hides differences: 60 shows the same for 4 ms and 15 ms of work. Compare the milliseconds.
- The device emulator changes the screen size, not the speed (measured).
- GPU time is noisy when other programs run. Measure before and after, back to back, several times.
- **Prove your tool can see a problem:** add something heavy on purpose and check that the number moves.

After release, the [performance dashboard](https://create.roblox.com/docs/performance-optimization/monitor) shows frame rate, memory and crashes from real devices. Roblox's list of tools: [identify](https://create.roblox.com/docs/performance-optimization/identify).
