# starter-place: a small game to begin with

One large button, one coin for each press. Small, but the hard parts are done: the server owns the coins, they are saved, the numbers can be changed while the game runs, and a test plays it.

## From an empty computer to "it runs in Studio"
1. Install [Roblox Studio](https://create.roblox.com/docs/studio/setup), start it once and sign in. For the text files, an editor such as [VS Code](https://code.visualstudio.com) helps.
2. Install [Rokit](https://github.com/rojo-rbx/rokit), which fetches all other tools. Open a terminal and paste one line, then close the terminal and open a new one.
   - Mac, Linux: `curl -sSf https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.sh | bash`
   - Windows (PowerShell): `Invoke-RestMethod https://raw.githubusercontent.com/rojo-rbx/rokit/main/scripts/install.ps1 | Invoke-Expression`
3. Get this kit: on its GitHub page the green button **Code**, then **Download ZIP**, and unpack it. Copy the **whole folder `code`** of the kit to where your games live, and call the copy `my-game`. (Not only `starter-place`: it uses the folders beside it.)
4. In the terminal, go there: `cd path/to/my-game`. Then `rokit install`. It asks whether you trust the tools: answer `y`.
5. `cd starter-place`, then `rojo plugin install`. That puts the Rojo plugin into Studio.
6. `lune run test`. The last line should say `6 passed, 0 failed`: the game works, without Studio.
7. `rojo build -o my-game.rbxl`, and open `my-game.rbxl` with a double click. Studio starts with your game in it.
8. `rojo serve`, and leave that terminal open. In Studio: tab **Plugins**, **Rojo**, **Connect**. From now on Studio follows your files.
9. Press **Play** (F5) and press the green button. The counter goes up.
10. Change `title = "My game"` in `src/client/Main.client.luau`, save the file, press Play again. This is how you work from here on.

## What is where

| File | What it does |
|---|---|
| `default.project.json` | which file goes where in the game; also the floor and the spawn |
| `src/client/Main.client.luau` | the screen: button and counter |
| `src/server/Main.server.luau` | coins, joining, leaving, saving |
| `src/server/Numbers.luau` | the numbers you may want to change |
| `src/server/SaveShape.luau` | what is kept of a player |
| `test.luau` | builds the place and plays it: pressing, cheating, leaving, an outage |

The bricks come from `../ui-kit`, `../saves` and `../live-numbers`. Each has its own README.

## Your first own feature: a second button that costs coins
1. `Numbers.luau`: add its price. `SaveShape.luau`: add what one gets for it, with a step for older saves.
2. `default.project.json`: add a second RemoteEvent beside `Press`.
3. `Main.server.luau`: check the price, take the coins, give the thing. All three on the server.
4. `Main.client.luau`: the button. It only fires the event.
5. `test.luau`: one check that it works, and one that it does nothing without enough coins.

## Traps
- **Studio forgets.** In Studio the saves live in memory, so that a test can never harm a real player's save. Every Play begins at 0 coins.
- **Edit files, not Studio.** What you type into a script in Studio is overwritten by the next change of its file.
- **Never believe the device.** An event may say "I pressed". It must not say how many coins there are: anyone can send anything. More: [security](../../design/security.md).
- `[Live] ... no answer, 1 stays` in the output: Roblox gave no live values, for example because the place is not published yet. The defaults stand; nothing is broken.
- Before real players come, read "Before real players come" in [saves](../saves/README.md).
- The test does not draw anything. How it looks you only see in Studio: try a phone there too (**Test**, **Device**).
