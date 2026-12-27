# Anime-style moves

"Anime" here means: hold still, explode, freeze on the hit, settle. A move reads as strong because of **contrast in timing**, not because of more particles.

## The shape of a move
1. **Wind-up:** go the opposite way and squash. Longer than you think.
2. **Burst:** the fastest change of the whole move, 0.05–0.1 s, very stretched.
3. **Freeze:** nothing moves for a few frames.
4. **Overshoot and settle:** past the rest pose, back, rest.

Every move ends exactly where it began, so the next can start at any time.

## A burst, as key poses
`long` is the size along the direction of travel (the other sizes shrink to match), `lean` is degrees nose-down, `surge` is studs ahead of the true position (picture only).

| time (s) | lean | surge | long | what |
|---|---|---|---|---|
| 0.00 | -5 | -0.3 | 0.90 | pulls back |
| 0.08 | 18 | 1.0 | 1.40 | gone |
| 0.25 | 10 | 0.6 | 1.15 | |
| 0.40 | -3 | 0 | 0.95 | overshoot |
| 0.50 | 0 | 0 | 1.00 | rest |

Store moves as such tables and blend between neighbouring rows. Editing a move is then editing numbers.

## Effects and timing
A guess to start from. Tune by eye.

| Effect | Small hit | Big hit | Finisher | How |
|---|---|---|---|---|
| Freeze frame (s) | 0.03 | 0.06 | 0.1 | stop your animation clock, keep the camera alive |
| Field of view kick | +5% | +10% | +15% | fades as `exp(-5t) * cos(10t)` |
| Camera tip (degrees) | 0 | 2 | 4 | same fade, alternate sides |
| Speed lines (strength 0–1) | 0.3 | 0.6 | 1 | fade over ~0.5 s |
| Afterimages | 0 | 2 | 3 | dropped 0.05, 0.1, 0.15 s after the burst, fade over ~0.3 s |
| Two-colour impact picture (s) | 0 | 0 | 0.1 | dark sheet behind, character lit bright |
| Ground ring, cracks | no | at take-off | yes | |

Only every so often give the finisher. If everything is huge, nothing is.

## How to build each
- **Smear:** stretch the model along its travel (1.4–1.6) for 2–4 frames, and/or leave half-transparent copies behind (copy only the biggest parts; make them once and reuse).
- **Speed lines:** thin `Frame`s on a `ScreenGui` pointing at the character. Each keeps its place and grows and shrinks. Do not make them jump around: that flickers.
- **Camera zoom:** when you widen the field of view, move the camera closer too, so the character stays the same size and the world rushes away.
- **Shake:** keep a number `trauma` 0–1, add 0.2–0.4 per hit, lower it by about 2 per second; offset = `noise * trauma²`.
- **Aura:** flame shapes rising behind the character, not in front of the face.

## Safety and fairness
- **Flashes can cause seizures.** No more than 3 large flashes in any second ([WCAG](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html)), never full white. Count them in code and drop the extra ones.
- Offer a calm setting that removes shake, zoom and flashes.
- Freeze frames are **picture only**. Never stop the game's own clock in multiplayer.
- Weak phones: fewer parts, no highlights, shorter trails. The move itself stays.
- Make all effect parts once at the start and move them off-screen when unused; creating them mid-action stutters.
