# Placing things so that they fit side by side

**Good for:** building games on a phone, where a finger is thick and a grid is fine.

Players want houses wall to wall, or a fence without holes. A plain grid gives them gaps: pieces have different widths, few of them a whole number of cells, and the finger is always a little off.

## Click to the neighbor, not to the grid

| Where the piece hangs | What it does |
|---|---|
| near something that stands there | it clicks **wall to wall** and in line with it: beside, behind, or into a hole between two |
| nothing near | the grid counts |
| player pulls it clearly away (2 to 3 studs) | it lets go and hangs free |

We measured it in one of our games: a made-up hand that is off by up to 6 studs tries to put a building beside another, 500 times.

| | Landed wall to wall |
|---|---|
| Grid only | 29 of 100 |
| Clicks to the neighbor | 97 of 100 |

## Show what will happen

- A thin line of light in the seam where two pieces will touch.
- No red around a place that is fine. Red only where it really cannot stand.
- After putting one down, the next copy hangs beside it already, so a row is a few taps.
- "Undo" within reach, and nothing is ever lost: a piece let go on a bad spot goes back to the hand or the bag.

## Test it without players

Write the made-up hand: all pairs of sizes, a random miss, with other pieces around. Count three things: touches its neighbor, hangs where it cannot stand, jumps to a place nobody meant. Then give it a hand that is off by three buildings: the test must fail, or it proves nothing.

Also look at it: two pieces can touch by the numbers and still show a gap, when the wall of the model is thinner than its box.

Code for the grid, the hand and undo: [code/placing](../code/placing/README.md).
