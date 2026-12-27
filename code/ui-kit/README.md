# ui-kit: buttons, tiles, counters, pop-ups

For screens that look finished on the first day and fit every device, from a small phone to a large monitor. Everything is made from Roblox's own objects and fonts: nothing to upload.

## Use it
1. Put `src` into ReplicatedStorage as a folder `kit` (in Rojo: `"kit": { "$path": "../ui-kit/src" }`).
2. In a LocalScript:

```lua
local kitFolder = game:GetService("ReplicatedStorage"):WaitForChild("kit")
local Kit = require(kitFolder:WaitForChild("Kit"))
local Theme = require(kitFolder:WaitForChild("Theme"))
local kit = Kit.new(Theme.Day)

local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local screen = kit:screen({ name = "Main", title = "My game", parent = gui })
local coins = kit:counter({ value = 0, parent = screen.right })
kit:button({ text = "Play", hue = "good", parent = screen.body, onTap = function()
	coins.set(1234)
	screen.popup("Well done", { kit:text("body", "You pressed it.") })
end })
```

3. Your own look: change `Theme.luau`, nothing else. No other file names a colour, except white.

## Files

| File | What it is |
|---|---|
| `Kit.luau` | **begin here**: makes a kit; texts and cards |
| `Theme.luau` | every colour, font, size and time. `Day` and `Night` |
| `Screen.luau` | a whole screen with header, body and pop-ups; keeps clear of the notch and of Roblox's own buttons |
| `Button.luau`, `Tile.luau`, `Counter.luau` | a button; a square one with a picture and a badge; coins |
| `Make.luau` | makes objects in one breath; rows and columns |
| `Fit.luau`, `Letters.luau` | sums: how large on this device; does the word fit; 12480 as "12.4K" |
| `../example.luau`, `../ui.spec.luau` | an example; the tests |

## Traps
- **Sizes are points for a phone** (`UDim2.fromOffset`). The screen itself grows up to 1.6 times on larger ones. Do not scale again yourself.
- `page = false` leaves the 3D world visible. Without it, the screen covers everything.
- `button.set({ text = ... })` also chooses the text size. A size of your own must be set after it.
- The widths in `Letters.luau` belong to Montserrat Heavy. With another font for buttons, measure them again, or long words will not fit.
- A gradient multiplies with the colour below it. That is why faces are white with a gradient on top.
- A missing `hue` or text role is an error at once, on purpose.

Why it looks and behaves like this: [the UI guide](../../ui/README.md).
