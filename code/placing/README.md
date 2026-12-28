# Placing: put things down and move them, with a finger

The cells under the piece say green, red or pale. It does not jump when you take it, stands straight along a street, turns with one tap on and one tap off, can be taken back, and the camera goes all round.

| File | What it is |
|---|---|
| `src/Grid.luau` | Cells: what stands where, and what the cells under a turned piece say |
| `src/Hold.luau` | The piece in the hand: no jump, no flicker, turning, snapping to a street |
| `src/Undo.luau` | Take back the last 30 steps |
| `src/Orbit.luau` | The building camera: pull, turn, tilt, zoom |
| `example.client.luau` | A plot with a street and three houses in the starter place |
| `placing.spec.luau` | The tests: `lune run tests/run placing` from `code/` |

## What makes it feel right
- **Keep the offset.** Where the finger took the piece stays under the finger. Without this, every take is a jump.
- **Stick a little.** On a grid, move on only when the finger is past 0.65 of a cell, not half: else the piece trembles.
- **Show the result, not the finger.** Draw the piece where it *would* stand (snapped), and the cells under that spot.
- **Red goes back.** Letting go on a bad spot puts it where it was. Nothing is lost.
- **Turn as a switch.** A button one holds down does not work while another finger holds the piece.
- **Pull the piece or pull the land**: what the finger starts on decides.

## Traps
- The example places on the device only. In a game the **server** keeps the grid: the device asks "piece 3 to x, z, turn", the server runs `Grid.put` itself and answers. Check that the numbers are finite and the piece is that player's.
- A cell counts when its middle is under the piece. Pieces narrower than a cell may cover none; `Grid.under` then says it does not fit.
- On a phone the camera has no right button: add two fingers (spread = zoom, twist = `Orbit.turn`), or two round buttons. The example has neither.
- Tested in a terminal. **Not tried in Studio in this form.**
