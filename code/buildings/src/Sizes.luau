--!strict
-- Sizes.luau: which of the three sizes of detail a building gets, by distance. No Roblox.
--   level = Sizes.level(distance, tall, level)     3 near, 2 middle, 1 far. Pass the level it has: it only changes a good way past the border.
local Sizes = {}
Sizes.NEAR, Sizes.FAR = 12, 35 -- distance in heights of the thing: a tower keeps its detail farther than a flower bed
Sizes.SLACK = 0.15

function Sizes.level(distance: number, tall: number, now: number?): number
	local far = distance / math.max(4, tall)
	local function by(x: number): number
		return if x < Sizes.NEAR then 3 elseif x < Sizes.FAR then 2 else 1
	end
	if not now then
		return by(far)
	end
	local nearer, farther = by(far * (1 + Sizes.SLACK)), by(far * (1 - Sizes.SLACK))
	if nearer > now then
		return nearer
	elseif farther < now then
		return farther
	end
	return now
end

return Sizes
