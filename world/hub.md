# A hub world

The hub is where players start, meet each other and choose what to do. Mostly it must answer one question without words: **"Where do I go next?"**

This comes from reading design writing and Roblox forum posts about hubs. We have **not measured** it with players. Links are the sources.

## Size

- A character walks 16 studs a second by default. A hub 320 studs wide takes 20 seconds to cross.
- Small and full beats big and empty. Creators often report that big lobbies feel sparse and far ([forum feedback](https://devforum.roblox.com/t/any-tips-on-how-to-improve-this-lobby/1059675)).
- In a small world a minimap or compass solves nothing. The problem is clutter, not distance.

## Arrival

- Spawn players **facing the goal**, with it visible in the normal phone camera, no tilting.
- The first thing they meet on the path is the main activity, not a shop.
- Players look where they walk, and rarely up, unless something pulls them ([Unity on level design](https://unity.com/blog/level-design-basics)).

## One big landmark

A castle, tower or giant statue that means "the goal".

- It breaks the skyline and differs from its surroundings in shape, size, colour or light ([landmarks](https://gamedeveloper.com/design/what-mario-learned-from-mickey-mouse---part-3-decision-making-and-weenies)).
- A sharp, angular shape stands out among round ones, and the reverse.
- **Only one thing shines brightest.** If every sign, shop and fountain glows, the eye has nowhere to go.
- Check it from spawn and from each entrance. Trees and roofs hide landmarks more often than you think.

## One clear path

- The main path is wider and brighter than side paths.
- Side areas are dimmer, but not hidden. Exploring is fun.
- At every crossing give a **second cue**: a lamp, a flag, an arch, a character looking the right way.

## Show progress in the world

Let the world itself fill up as the player gets on: a flag goes up, a wall gets built, a shelf fills with trophies. Young children read "a thing fills up" more easily than a progress bar ([study](https://faculty.washington.edu/alexisr/HiddenSymbols.pdf)). Make the next target look open, and the later ones closed.

## Helpers on screen (few)

Roblox uses the top left corner, and the thumbs use both bottom corners. So:

1. A marker floating over the next target (in the world, costs no screen space).
2. A short counter, such as an icon and "3 / 8". Tapping it can show the way.
3. An arrow for new players or players who have stood still for a while. Hide it once they know.

## Do not force the walk

A walk is nice the first time and a chore the twentieth. After a round, let the player start the next one with **one tap** from the result screen. Keep the world for the things a menu cannot give: first meetings, things that changed, celebrations.

## Build order

1. Grey blocks only: spawn, landmark, paths, places. Walk it on a phone.
2. Time each walk. Move places until nothing is boring.
3. Then make it pretty, from a small set of reused pieces (a few dozen is our guess, not a rule).
4. Run [find_faults.luau](find_faults.luau) and walk every path again.

## Test

Give a phone to someone who never saw the game and say nothing. Watch: where do they look, where do they walk first, how long until they find the main activity?
