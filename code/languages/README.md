# languages: your game in the player's language, while it runs

You keep writing English on your labels. A table has the other languages; whoever's Roblox speaks one of them reads it.

| File | What it is |
|---|---|
| `src/Tongues.luau` | writes the words on all labels (device) |
| `src/Tongue.luau` | one text; thousands; capital letters; width of letters |
| `languages.spec.luau` | the tests of `Tongue` |

1. Make a file `Words.csv` and let Rojo put it into LocalizationService as `Words`:
```
Key,Context,Example,Source,es,pt
,,,Play,Jugar,Jogar
,,,Need {1},Faltan {1},Faltam {1}
```
2. On the device, before the first screen:
```lua
local tongue = game:GetService("ReplicatedStorage"):WaitForChild("languages")
require(tongue.Tongues).start({ game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"), workspace })
```

**Traps**
- `{1}` stands for a number or a name that changes. One row does for "Need 5" and "Need 700".
- Write numbers with `Tongue.number`. "12,500" reads as twelve and a half in many languages.
- Words get longer. Whoever measures a text first asks `Tongue.of`, and measures that.
- Names of players: `AutoLocalize = false` on that label.
- Translations made by a machine want a second reader. [tools/check-words](../../tools/check-words/README.md) finds lost `{1}`, changed numbers and texts that are too long.

`Tongue` is tested in the terminal. `Tongues` comes from one of our games; **in this shape it has not been tried in Studio**.
