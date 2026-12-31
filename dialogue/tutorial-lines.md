# Tutorial lines: show, do not tell

The best tutorial line is the one you do not need. Point, then let the player try.

## Order

1. Can the screen, a glow or the level itself teach it? Then no words.
2. Else: one line, shown at the moment it is needed.
3. Wait for the player to do it. Move on when they did, not when a timer ends.
4. Praise in two words, then the next step.

## Good and bad pairs

| Bad | Good |
|---|---|
| "Welcome! In this game you collect seeds, plant them and sell the plants." | Arrow on one seed. "Pick it up!" |
| "Press the jump button on the lower right to jump over obstacles." | A low log across the only path. The jump button pulses. |
| "Coins can be spent in the shop to buy upgrades." | The first upgrade costs exactly the coins just earned. "Treat yourself." |
| "Enemies are dangerous, so you should avoid them." | A sleeping dog beside the path. It growls when you come near. |
| "Good job! You have successfully completed the first step." | "Nice!" and a sound |
| "There are many things to discover, such as pets, trading and houses." | Nothing yet. Each one is shown when the player reaches it. |

## Rules

- At most about 8 words a line in the first minute.
- Name what the player sees ("the red door"), not menu words.
- Say the control for this device, or show the button itself. `UserInputService.PreferredInput` tells you if it is touch, gamepad or keyboard.
- Never block the screen with a box while asking the player to act.
- Never make the rest of the screen dead while you wait ([why](../design/guide-that-suggests.md)).
- A returning player skips the tutorial.
- Do not change what a button does under the player's finger (for example "Open" turning into "Play" in the same spot).

## Test it

Give a phone to someone who does not know the game. Say nothing. Every place where they stop or look up at you needs a fix, usually in the level, not in the words. Also count how many new players finish each step, with [funnel events](https://create.roblox.com/docs/production/analytics/funnel-events).
