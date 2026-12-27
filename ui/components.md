# Component recipes

Make each of these **once**, as a function, and use it everywhere. The same button written four times will look four ways.

## Shared values

| Token | Value |
|---|---|
| Corner: chips / buttons and cards / pop-ups | 8 / 14 / 24 (`UICorner`, Offset) |
| Pill (bars, currency) | `UDim.new(0.5, 0)` |
| Outline: buttons / panels | 2 / 3, near-black (`UIStroke`) |
| Spacing | 4, 8, 12, 16, 24, 32 |
| Lip (the button's thickness) | 4, or 9 % of the height, the face colour about half as bright |
| Dim behind a pop-up | black, `BackgroundTransparency = 0.45` |

Put colours and sizes in one `Theme` module, named by job (`primary`, `buy`, `danger`), not by colour.

## Button
Layers, back to front: a transparent `TextButton` (the thing you tap) > a **lip** frame in the dark colour > a **face** frame, shorter by the lip, with a top-to-bottom gradient > the word.

```lua
local function button(parent, text, top, bottom)
	local hit = Instance.new("TextButton")
	hit.Size, hit.BackgroundTransparency, hit.Text = UDim2.fromOffset(200, 56), 1, ""
	hit.AutoButtonColor = false

	local lip = Instance.new("Frame")
	lip.Size, lip.BackgroundColor3 = UDim2.fromScale(1, 1), bottom:Lerp(Color3.new(), 0.5)
	lip.Parent = hit

	local face = Instance.new("Frame")
	face.Size, face.BackgroundColor3 = UDim2.new(1, 0, 1, -4), Color3.new(1, 1, 1)
	face.Parent = hit

	local shade = Instance.new("UIGradient")
	shade.Rotation, shade.Color = 90, ColorSequence.new(top, bottom)
	shade.Parent = face

	for _, f in { lip, face } do
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 14)
		corner.Parent = f
	end
	local edge = Instance.new("UIStroke")
	edge.Thickness, edge.Color = 2, Color3.fromRGB(10, 10, 20)
	edge.Parent = lip

	local word = Instance.new("TextLabel")
	word.Size, word.BackgroundTransparency, word.Text = UDim2.fromScale(1, 1), 1, text
	word.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
	word.TextSize, word.TextColor3 = 24, Color3.new(1, 1, 1)
	word.Parent = face
	local outline = Instance.new("UIStroke") -- on a label this outlines the letters
	outline.Thickness = 2
	outline.Parent = word

	local function press(down)
		face:TweenPosition(UDim2.fromOffset(0, down and 4 or 0), "Out", "Quad", down and 0.05 or 0.12, true)
	end
	hit.MouseButton1Down:Connect(function() press(true) end)
	hit.MouseButton1Up:Connect(function() press(false) end)
	hit.MouseLeave:Connect(function() press(false) end)
	hit.Parent = parent
	return hit -- connect to .Activated
end
```

Use `Activated` for the action: it works for mouse, touch and gamepad.

| State | Look |
|---|---|
| Normal | Gradient face, lip, outline |
| Pressed | Face sinks onto the lip |
| Off | Grey face, no shine; a tap says why |
| Robux price | One colour kept for Robux only, the Robux sign and the number |

## Tile (square button at the screen edge)
56 to 64 square. Picture fills it; **one word** across the lower edge of the picture, with a dark outline on the letters. A red dot (16) on the top right corner when something waits. Stack 3 to 5 in a column with 8 gap; more go behind a "More" tile.

## Bar
A dark rounded track (16 to 24 tall), a bright fill inside it, a number on top ("7/10"). Fill with `UDim2.fromScale(value, 1)` and tween the size over 0.4 s. A corner does not clip its children, so give the fill its own `UICorner`.

## Card
Frame, corner 14, 12 padding inside, 8 between cards. The **border colour is the rarity**, plus a second cue (stars or pips). Order from top: picture, name, one number, button. Use a `UIGridLayout` in a `ScrollingFrame`, and add 3 points of `UIPadding` so borders are not cut off.

| Rarity | Colour | Pips |
|---|---|---|
| Common | #9CA3AF | 1 |
| Uncommon | #22C55E | 2 |
| Rare | #3B82F6 | 3 |
| Epic | #A855F7 | 4 |
| Legendary | #F59E0B | 5 |

## Pop-up
- A full-screen dim that is a `TextButton` with `Active = true`, so taps do not fall through.
- One board in the middle, at most 460 wide and 40 narrower than the screen, corner 24.
- Title on top; X top right, square, red, at least 44.
- One to three buttons at the bottom, one of them the large one.
- Only one pop-up at a time. Queue the others.

## Toast (short message)
One line near the top, never over the buttons or the aim. 0.2 s in, 2 to 2.5 s shown, 0.2 s out.

## Currency pill
Icon, number, a "+" if it can be bought. Over 1,000 use commas (12,480); from a million, 1.25M. Round down, so nobody sees more than they have.

## Settings controls
| Control | Recipe |
|---|---|
| On/off | a pill about 56 x 28 with a round knob that slides in about 0.2 s; colour **and** knob position show the state; the whole row takes the tap |
| Slider | a thin track with a filled part, a round handle and the value beside it; give it a tap area 44 high; react to drag anywhere on the track |
| Tabs | the chosen tab has the accent colour **and** a second mark (underline, raised shape) |
| Delete, reset | a different colour from "buy" and "play", and a second "Are you sure?" step |

## Screen and script
Keep the code that **builds** a screen apart from the code that **makes it work**. The names of the parts are the contract between the two: list them, and keep them when you restyle. Then a new look cannot break the buttons.

## Don't forget the empty state
An empty list says what will be there, with one button to get the first one.

## Things that cost money
Check [Roblox's monetisation rules](https://create.roblox.com/docs/production/monetization) before you sell anything. Random paid items must show their odds, and `PolicyService` says where they are not allowed at all.
