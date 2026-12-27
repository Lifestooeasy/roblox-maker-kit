--!strict
-- MIT licence. LoaderPlan: decides how each thing is shown. Plain numbers only, so it runs and is tested outside Roblox.
--   plan(things, x, z, have, settings) -> want, used   want[id] = "full" | "far" | nil (not shown); used = parts
--   nextJob(things, x, z, have, want)  -> id | nil     the ONE thing to change in this frame

export type Level = "full" | "far"
export type Thing = { id: number, x: number, z: number, cost: { full: number, far: number } }
export type Settings = {
	full: number, -- studs: full detail within
	far: number, -- studs: shown at all within
	gap: number, -- studs more before something shown drops a level (stops flicker)
	budget: number, -- parts, all things together
}
export type Shown = { [number]: Level }

local Plan = {}

local function distance(t: Thing, x: number, z: number): number
	local dx, dz = t.x - x, t.z - z
	return math.sqrt(dx * dx + dz * dz)
end

local function nearestFirst(things: { Thing }, x: number, z: number): { { thing: Thing, d: number } }
	local order = {}
	for _, t in things do
		local d = distance(t, x, z)
		if d == d then -- a broken position (NaN) would break the sort
			table.insert(order, { thing = t, d = d })
		end
	end
	table.sort(order, function(a, b)
		if a.d == b.d then
			return a.thing.id < b.thing.id
		end
		return a.d < b.d
	end)
	return order
end

function Plan.plan(things: { Thing }, x: number, z: number, have: Shown, s: Settings): (Shown, number)
	local want: Shown, used = {}, 0
	for _, one in nearestFirst(things, x, z) do
		local t, d = one.thing, one.d
		local now = have[t.id]
		local full = d <= s.full + (if now == "full" then s.gap else 0)
		local seen = d <= s.far + (if now then s.gap else 0)
		if full and used + t.cost.full <= s.budget then
			want[t.id], used = "full", used + t.cost.full
		elseif (full or seen) and used + t.cost.far <= s.budget then
			want[t.id], used = "far", used + t.cost.far
		end
	end
	return want, used
end

-- First whatever frees parts (farthest first), then whatever adds (nearest first)
function Plan.nextJob(things: { Thing }, x: number, z: number, have: Shown, want: Shown): number?
	local order = nearestFirst(things, x, z)
	for i = #order, 1, -1 do
		local id = order[i].thing.id
		if have[id] and (not want[id] or (have[id] == "full" and want[id] == "far")) then
			return id
		end
	end
	for _, one in order do
		local id = one.thing.id
		if want[id] ~= have[id] then
			return id
		end
	end
	return nil
end

return Plan
