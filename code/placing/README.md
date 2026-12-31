# Placing: put things down and move them, with a finger

The cells under the piece say green, red or pale. It does not jump when you take it, stands straight along a street, clicks wall to wall to its neighbour, turns with one tap on and one tap off, can be taken back, and the camera goes all round.

| File | What it is |
|---|---|
| `src/Grid.luau` | Cells: what stands where, and what the cells under a turned piece say |
| `src/Hold.luau` | The piece in the hand: no jump, no flicker, turning, snapping to a street |
| `src/Walls.luau` | Wall to wall: near another house it clicks to it, turns flat, and does not tremble |
| `src/Undo.luau` | Take back the last 30 steps |
| `src/Orbit.luau` | The building camera: pull, turn, tilt, zoom |
| `example.client.luau` | A plot with a street and three houses in the starter place; push one against another |
| `placing.spec.luau` | The tests: `lune run tests/run placing` from `code/` |

## What makes it feel right
- **Keep the offset.** Where the finger took the piece stays under the finger. Without this, every take is a jump.
- **Stick a little.** On a grid, move on only when the finger is past 0.65 of a cell, not half: else the piece trembles.
- **Click to the neighbour.** Rows look good when houses touch. Within 4 studs of a wall `Walls.click` offers: fronts in line, backs in line, the corner between two houses, else anywhere along the wall. Light up the shared wall (`Walls.shared`), so that one sees why it jumped.
- **What clicks needs a memory.** Give `Walls.click` the spot it gave you last. Without it, a hand that rests between two good places made the house jump more than ten times in five seconds; with it, twice at most (measured with a made-up hand that shakes by half a stud).
- **Show the result, not the finger.** Draw the piece where it *would* stand (snapped), and the cells under that spot.
- **Red goes back.** Letting go on a bad spot puts it where it was. Nothing is lost.
- **Turn as a switch.** A button one holds down does not work while another finger holds the piece.
- **Pull the piece or pull the land**: what the finger starts on decides.

## Traps
- The example places on the device only. In a game the **server** keeps the grid: the device asks "piece 3 to x, z, turn", the server runs `Grid.put` itself and answers. Check that the numbers are finite and the piece is that player's.
- `Walls` looks at all houses you give it, for every frame. With hundreds of them, give it only those nearby.
- Wall to wall goes past the grid's steps. `Grid.put` still takes it, because a cell belongs to the house that covers its middle. A strip narrower than a cell between two houses stays unused.
- A cell counts when its middle is under the piece. Pieces narrower than a cell may cover none; `Grid.under` then says it does not fit.
- On a phone the camera has no right button: add two fingers (spread = zoom, twist = `Orbit.turn`), or two round buttons. The example has neither.
- Tested in a terminal. **Not tried in Studio in this form.**
