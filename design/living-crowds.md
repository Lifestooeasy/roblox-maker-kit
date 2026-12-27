# Living crowds: little people who tell the player what to do next

Old park-building games had a trick that still works: the park is full of little guests, and each of them has a name, a mood and an opinion. You can watch one for ten minutes. They make the world alive, and they are the best help text there is: "I am hungry, and there is no food here!"

Good for: parks, cities, shops, zoos, schools, any game in which the player builds and somebody should enjoy it. Ready code: [`code/crowds`](../code/crowds/README.md). Invent your own characters, names and lines; take the idea, not the figures of another game.

## Why it is cheap
The usual Roblox character is a small machine: a Humanoid, 15 parts, joints, animations, physics. A guest needs none of it.

| Usual way | Here |
|---|---|
| Humanoid, physics, collisions | anchored parts that touch nothing |
| 15 parts and joints | one or two parts; best is one low-poly mesh |
| animations | a bob and a tilt, worked out from the time |
| each part moved on its own | all in one call, [`BulkMoveTo`](https://create.roblox.com/docs/reference/engine/classes/WorldRoot#BulkMoveTo) |
| pathfinding for each one | one map of the ways for each place, shared by all who go there |
| everybody thinks in every frame | each thinks once a second, a few in each frame |
| a ClickDetector in each | one sum when the player taps: who is closest to the line from the camera through the finger? |
| the server sends where they are | the server knows nothing of them; each device has its own crowd |

Two ideas do most of it:
- **Write down the step, not the place.** "From A at 10.0 s to B at 12.5 s" is noted once. Where somebody is in between is one small sum, and only for those who are drawn.
- **The eye forgives.** Far away, every fourth frame is enough. Off the screen, nothing is needed. Inside a building, nobody is drawn.

## What one person costs
| | Cost | |
|---|---|---|
| Memory for the thinking | about 2.5 KB | measured in a terminal (Lune) |
| Thinking and walking, 200 people | about 3 millionths of a second a frame, the worst frame about 150 (400 points of ways, 20 places) | measured in Lune on a fast laptop; a cheap phone is many times slower |
| Where 200 people are | about 4 millionths of a second a frame | measured, the same way |
| Drawing on a PC, 200 people with two parts | 400 parts in one call, under 1 ms of script | planned, not measured |
| Drawing on a cheap phone, 60 people | 120 parts, under 1 ms of script | planned, not measured |
| Network | nothing | by design |
| A usual character with a Humanoid | many times more: 15 or more parts, joints, animation, physics | not measured here |

`lune run crowds/measure` gives the first three on your computer. For the rest, open the MicroProfiler on a real phone ([measure](../performance/measure.md)).

**Budget to begin with:** 200 on a PC, 60 on a phone, and a rule that takes a quarter away when frames get slow. 60 people in a small street look like a crowd; 200 in an empty field do not. Build the streets narrow. Streets need no grid: points joined by lines, in any shape, are enough, and cars can use the same drawing.

## What to do with them
Each of these is small, and together they make a toy:

1. **Tap one:** name, mood, wants, last thought. One bubble for all, never one each.
2. **Lift one:** they flail and complain. Put them down next to the snack bar and they thank you.
3. **Build something:** everybody around stops, turns and jumps. The cheapest reward there is.
4. **Follow one** with the camera. Players choose a favourite; let them.
5. **Queues.** A long line is a message anybody can read: this is popular, build another one.
6. **Mood you can see from afar:** happy people hop and walk fast, cross ones hang their heads and drag their feet.

A tap on a person must never be in the way of the main thing. If the player drags buildings, the building wins: take the tap for a person only when the finger comes up without having moved.

## Thoughts tell the player what to do next
Write a line for every rule of your game that the player can act on. If a line helps nobody decide, it is decoration: keep a few, for charm.

| The rule | The thought | What the player does |
|---|---|---|
| hungry, no food anywhere | "I am hungry, and there is no food here!" | builds a snack bar |
| a place is far away | "Too far to walk!" | builds a second one, or a shorter way |
| a queue is full | "That line is too long for me." | builds another, or makes it larger |
| something smells nearby | "It smells here!" | moves the bins |
| no path to a door | "No path leads to the Big Slide!" | builds a path |
| too dear | "My pockets are empty." | lowers the price |
| it worked | "What a good soup!" | is glad, and builds on |

How to write them:
- **True, always.** A thought that sends the player the wrong way is worse than none. Test it: do what the thought says, and check that the number goes up.
- **Name the thing.** "The bench should stand by the pond!" and not "I wish things were better placed".
- **Say what is missing, not what is wrong**, wherever there is a choice.
- **Under ten words.** It is read in two seconds on a small screen.
- **Count them.** "14 people want food" is a to-do list. The most frequent complaint is the next quest, without a quest system.
- **Seldom and short.** One thought to be seen at a time, every few seconds, and none while the player is choosing.

## Traps
- **Money.** What happens on a device can be changed by its owner. A coin that a guest drops there is only for show; the server counts the income by its own rule.
- **Other players see other people.** Each device has its own crowd. That is fine for guests, and wrong for anything two players talk about: a rare visitor, a thief. Those belong on the server.
- **Too many complaints.** If everybody moans, the player feels bad and does not know where to begin. Let the mood go back to calm by itself, and praise as often as you complain.
- **Everybody to the nearest one.** Mix a little chance into the choice, or one stall is full and its neighbour empty.
- **The hiccup.** After a frame that took a second, nobody should think twice to catch up.
- **Changing the world.** When a street goes, people standing on it must find the next one, and so must every door. Test that first: it breaks first.
- **Everything new in one frame.** After a change all maps of the ways are out of date. Work out two in a frame and let the others wait a blink.
