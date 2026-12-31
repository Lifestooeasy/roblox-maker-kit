# Every button answers

**Good for:** the kind of fault no error log shows. The player taps, nothing happens, the player leaves.

## The rule

| When | What the player gets |
|---|---|
| within 0.3 s of the touch | a **sign**: the button moves, the crate shakes, a sound. Also when the server is slow |
| after about 2 s without an answer | "Slow connection..." |
| after about 12 s | everything works again, and nothing was taken |
| the server says no | the reason as a number: "40 more coins", "None left", "Level 5" |
| the button cannot work now | it is grey, **and still says why when tapped** |

And: two quick taps never buy, open or send twice. Lock the button until the answer is there.

What is opened deserves special care (eggs, crates, packs, gifts): it is the best moment of the game and the one that waits for the server. Let the thing itself shake at the first touch, and start the show when the answer arrives.

Things in the world that belong to somebody else should not look as if you could open them. Hide them, or write whose they are.

## Faults we found on phones

| What the player sees | Why | Fix |
|---|---|---|
| A black field over the left half on the first touch | the default movable thumbstick shows its area and fades it out | see below |
| A button works with one hand but not while walking | a second finger was treated as the same touch | test every button with a thumb on the stick |
| A tap on the card presses the button behind it | a frame lets touches through | `Active = true` on windows |
| Nothing can be pressed though all looks fine | an invisible button or a dark layer covers the screen | `Visible = false` when it is done, not only transparent; no covers for hints |
| The second tap of an impatient player lands on a new page | the page changes under the finger | ignore taps for the first moment of a page |
| A button at the edge does not react | it is under 44 points, or the notch or top bar covers it | [phone-first.md](phone-first.md) |
| The menu on the left is half hidden | card, chat and buttons fight for the same corner | draw all of them at once on 667 x 375 |
| Screens are gone after a fall | `ResetOnSpawn` | `false`, and die once on purpose before each release |
| Text runs over the button in another language | only English was looked at | [languages](../marketing/languages.md) |

The black field: Roblox's script fades the field's transparency itself, so do not set that. A see-through gradient on it hides the field and leaves the stick alone. It goes by the name of Roblox's own frame, which may change; look once after each larger Roblox update.

```lua
-- LocalScript
local gui = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
local function clear(o: Instance)
	if o.Name == "DynamicThumbstickFrame" and o:IsA("Frame") and not o:FindFirstChild("Clear") then
		local none = Instance.new("UIGradient")
		none.Name = "Clear"
		none.Transparency = NumberSequence.new(1)
		none.Parent = o
	end
end
for _, o in gui:GetDescendants() do
	clear(o)
end
gui.DescendantAdded:Connect(clear)
```

## The check

Let a program find the buttons by itself; a list that somebody keeps is always missing one. For every page, on the smallest phone and on a computer:

1. Press each button as a finger does: down, up; in the middle and 4 points from the edge; once more with another finger on the stick.
2. Was there a sign, an effect, or a reason? Does anything lie over it?
3. Press twice, fast. Bought once?
4. Let the server wait 2 and 8 seconds, refuse, and never answer. Does the page work afterwards?
5. Count what could not be reached (Roblox's own purchase window, teleports) and say so.

Plant one dead button and see that it is found. Then do the round by hand on a real phone: a program does not feel that a thumb covers the thing it presses.
