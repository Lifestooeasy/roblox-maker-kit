# Phone first

Most Roblox players are on phones. Design for the small screen first; bigger screens are easy afterwards.

## Points, not pixels
Roblox UI units are not screen pixels. A phone with a 2436 x 1125 display is about 812 x 375 units. Below, "points" means these units.

## Sizes to test

| Device in Studio's device emulator | Points (landscape) | Why |
|---|---|---|
| iPhone SE (or iPhone 7) | 667 x 375 | The smallest screen worth supporting. If it fits here, it fits |
| A recent notched iPhone | about 850 x 390 | Notch on the side, home bar below |
| iPad | about 1180 x 820 | Much taller shape; things drift apart |
| 1080p desktop | 1920 x 1080 | Mouse, lots of space; do not stretch |

If your game allows portrait, also test about 375 x 812.

## Safe area and Roblox's own UI
- `ScreenGui.ScreenInsets`: leave it on `CoreUISafeInsets` (the default) for anything you can press. `DeviceSafeInsets` keeps clear of the notch, but can lie under Roblox's top bar. `None` is only for backgrounds that should reach the edges.
- The top bar (menu, chat) takes the top of the screen, about 58 points on a phone. Its size has changed before, so read `GuiService.TopbarInset` instead of typing a number.
- A full-screen page is often two `ScreenGui`s: a backdrop with `ScreenInsets = None`, and the content with safe insets.

## The thumbs
If your game has walking, Roblox draws controls you must not cover. These are the values of the default controls when we read them; check them on your devices.

| Zone | Where (inside the safe area) |
|---|---|
| Thumbstick | Left 40 % of the width, lower two thirds |
| Jump, small screens (short side up to 500) | 70 point button; left edge 95 points from the right, top 90 from the bottom |
| Jump, larger screens | 120 point button; left edge 170 from the right, top 210 from the bottom |

- Good places for your buttons: a column on the right above the jump button, the top strip, the bottom centre.
- A game with no walking (cards, aiming, puzzle) can hide the controls with `GuiService.TouchControlsEnabled = false` and use the bottom corners.

## Touch sizes

| What | Size (points) |
|---|---|
| Smallest thing you can tap | 44 x 44 (Apple's long-standing 44 pt rule) |
| Normal button | 48 x 48 ([Material](https://m2.material.io/design/usability/accessibility.html) says 48) |
| Main button (Play, Buy, Claim) | 56 to 72 tall |
| Gap between buttons | at least 8 |
| Margin from the safe edge | 12 to 16 |

A small icon may have a larger invisible button around it.

## Text

| Use | Size |
|---|---|
| Small labels | 14 |
| Body | 18 |
| Button words | 22 |
| Page titles | 28 |
| Big numbers | 40 to 64 |

[Roblox's advice](https://create.roblox.com/docs/production/publishing/adaptive-design) is to test text on real small devices.

## Scaling
Build once for a phone, in `Offset` points. Anchor each group to a screen edge with `AnchorPoint` and `Position` in `Scale`. Then grow everything on big screens with one `UIScale`:

```lua
-- LocalScript. gui is your ScreenGui, root is a Frame that fills it.
local scale = Instance.new("UIScale")
scale.Parent = root

local function fit()
	local size = gui.AbsoluteSize
	if size.X < 1 then return end -- not known yet; the signal fires again
	local s = math.clamp(math.min(size.X / 900, size.Y / 480), 1, 1.6)
	scale.Scale = s
	root.Size = UDim2.fromScale(1 / s, 1 / s) -- keeps root exactly screen-sized
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
fit()
```

It only grows (1.0 to 1.6), so a button never gets smaller than you drew it. 900 x 480 and 1.6 are values that worked for one of our games.

## Which input?
To choose "Tap" or "Click", read `UserInputService.PreferredInput` and listen for changes. `TouchEnabled` is true on touch laptops too.
