--!strict
-- Grow.luau: a small show when something is built or gets bigger: it squats, springs up, overshoots and settles. A sum of the time. No Roblox.
--   local tall, wide, swap = Grow.pose(t)      t: seconds since it began. Scale height by tall and width by wide; when swap turns true, exchange old for new.
-- Because it is a function of t alone, skipping is Grow.pose(Grow.LONG), and nothing can be left half done.
local Grow = {}
Grow.SQUAT, Grow.LONG = 0.25, 1.1 -- seconds

function Grow.pose(t: number): (number, number, boolean)
	if t >= Grow.LONG then
		return 1, 1, true
	elseif t < Grow.SQUAT then
		local k = math.max(0, t / Grow.SQUAT)
		return 1 - 0.35 * k, 1 + 0.2 * k, false
	end
	local k = (t - Grow.SQUAT) / (Grow.LONG - Grow.SQUAT)
	local swing = math.exp(-4 * k) * math.cos(3 * math.pi * k) * (1 - k)
	return 1 - 0.35 * swing, 1 + 0.2 * swing, true
end

return Grow
