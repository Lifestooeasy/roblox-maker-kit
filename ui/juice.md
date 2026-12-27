# Juice: motion and feedback

"Juice" is what makes a tap feel good. Add it after the layout works. All values are starting points from design guides ([Material motion](https://m2.material.io/design/motion/speed.html)) and from our own judgement.

| What | Time | Easing | Change |
|---|---|---|---|
| Button down | 0.05 to 0.1 s | Quad Out | sink onto the lip, or scale 0.95 |
| Button up | 0.12 to 0.2 s | Back Out | back to normal |
| Pop-up opens | 0.22 to 0.28 s | Back Out | scale 0.85 to 1 |
| Pop-up closes | 0.15 to 0.2 s | Quad In | scale to 0.95, fade |
| Dim behind pop-up | 0.2 s | Linear | |
| Page change | 0.3 to 0.38 s | Quad InOut | |
| Panel slides up | 0.25 to 0.3 s | Cubic Out | |
| Tab switch | 0.15 to 0.2 s | Quad InOut | |
| Card comes in | 0.28 s, the next one 0.05 s later | Back Out | scale 0.6 to 1 |
| Number counts up, small | 0.3 to 0.4 s | Quint Out | |
| Number counts up, big reward | 0.6 to 1 s, never over 1.2 s | Quint Out | tap to skip |
| Coins fly to the purse | 0.45 to 0.7 s each, 0.03 s apart, 12 to 24 coins | Quad In | purse bumps to 1.15 |
| "New" dot pulses | 0.8 s loop | Sine InOut | scale 1 to 1.08, stops when seen |
| Result rows | 0.15 to 0.25 s apart | Back Out | best one last |
| "No" shake (refused, wrong code) | 0.3 s | Quad | 6 points left and right, 3 times, with red text |
| Screen shake | 0.2 / 0.3 / 0.5 s | Quad Out | 2 / 4 / 8 points |

Rule of thumb: things coming in slow down (`Out`), things leaving speed up (`In`), and leaving is quicker than coming.

A list that scrolls can fade out at the edge where there is more: a small frame with a `UIGradient` whose transparency follows `CanvasPosition`.

## Pop: the one function you will use most
```lua
local TweenService = game:GetService("TweenService")

local function pop(object, from, seconds)
	local scale = object:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = object
	end
	scale.Scale = from or 0.85
	TweenService:Create(scale, TweenInfo.new(seconds or 0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
end
```

## A reward, step by step
1. 0 s: the tapped button answers.
2. 0.08 s: coins or items start flying.
3. 0.14 s: the number starts counting.
4. Last: the best news (new record, rare item), with a short freeze, a bigger pop and its own sound.
5. The "Next" button can be tapped at any time. Never lock the player out.

Layers 0.06 to 0.15 s apart read as one rich moment. All at once reads as a flash; far apart reads as lag.

## Limits
- Big effects for big moments only. If everything shakes, nothing matters.
- At most three things looping at once. Nothing moves in a menu at rest except a "new" dot.
- Tween `UIScale`, `Position` or `Size`. Do not tween `TextSize` or a text outline: it stutters.
- Sound carries half of the feeling. Give tap, refuse, buy, reward, open and close each a sound; raise the pitch a little for items that follow each other.
- Offer a "less motion" setting that keeps only the changes a player needs to understand.
