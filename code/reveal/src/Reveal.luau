--!strict
-- Reveal.luau: a cube hops, cracks, falls open and lets something out in a beam of light. About three seconds. Only the timing, as sums of the time. No Roblox.
--   local pose = Reveal.pose(t)      t: seconds since it began
--     pose.phase   "hop", "crack", "open", "shown"        pose.high: how high the cube is        pose.squash: its height factor
--     pose.cracks: 0 to 1          pose.fall: 0 = walls stand, 1 = flat on the ground          pose.beam: 0 to 1 (height and strength)
--     pose.rise: how far the thing has come up, 0 to 1
--   Skip: take Reveal.pose(Reveal.LONG). A tap may skip from the first moment.
-- WHAT is inside is decided before the show starts, by the server. The show knows nothing of it and is the same for everything.
local Reveal = {}
Reveal.HOPS = 3
Reveal.HOP, Reveal.CRACK, Reveal.OPEN, Reveal.RISE = 0.4, 0.6, 0.45, 0.6 -- seconds: each hop, cracking, falling open, the thing coming up
Reveal.LONG = Reveal.HOPS * Reveal.HOP + Reveal.CRACK + Reveal.OPEN + Reveal.RISE

export type Pose = { phase: string, high: number, squash: number, cracks: number, fall: number, beam: number, rise: number }

function Reveal.pose(t: number): Pose
	local pose: Pose = { phase = "hop", high = 0, squash = 1, cracks = 0, fall = 0, beam = 0, rise = 0 }
	t = math.max(0, t)
	local hops = Reveal.HOPS * Reveal.HOP
	if t < hops then
		local k = (t % Reveal.HOP) / Reveal.HOP
		pose.high = 4 * k * (1 - k) * (1 + math.floor(t / Reveal.HOP) * 0.5) -- each hop a little higher
		pose.squash = 1 - 0.25 * math.max(0, 1 - math.min(k, 1 - k) / 0.15)
		return pose
	end
	t -= hops
	if t < Reveal.CRACK then
		pose.phase, pose.cracks = "crack", t / Reveal.CRACK
		return pose
	end
	t -= Reveal.CRACK
	pose.cracks = 1
	local k = math.min(1, t / Reveal.OPEN)
	pose.phase, pose.fall, pose.beam = "open", k * k, k
	if t < Reveal.OPEN then
		return pose
	end
	local up = math.min(1, (t - Reveal.OPEN) / Reveal.RISE)
	pose.rise = 1 - (1 - up) ^ 3
	pose.beam = 1 - 0.7 * up -- the light steps back so that the thing is seen
	pose.phase = if up >= 1 then "shown" else "open"
	return pose
end

-- The odds as lines of text, from the same weights the draw uses. { { "Fox", 60 }, ... } -> { "Fox 60%", ... }. Show them before anything is bought.
function Reveal.odds(list: { { any } }): { string }
	local sum = 0
	for _, row in list do
		assert(row[2] > 0, "a weight must be more than 0")
		sum += row[2]
	end
	local out = {}
	for i, row in list do
		local share = row[2] / sum * 100
		local text = if share >= 10 then string.format("%.0f", share) elseif share >= 0.1 then string.format("%.1f", share) else string.format("%.2g", share)
		out[i] = `{row[1]} {text}%`
	end
	return out
end

return Reveal
