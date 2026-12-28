--!strict
-- Seats.luau: finds where somebody can sit on a shape, by measuring its triangles. No numbers typed by hand, so they stay right when the shape changes.
--   * Looked at from above on a fine grid: at each spot the highest triangle. So a seat always has free air over it.
--   * A spot counts if it is flat, between `lowest` and `highest`, and its neighbours are at about the same height (there is room for somebody).
--   * Of those, the ones nearest the front are taken first, and no two closer than `apart`.
-- Plain Luau: the corners may be Vector3 or anything with X, Y and Z. +Y is up.
--
--   local bench = Seats.find(triangles, { lowest = 0.8, highest = 1.6 })            -- a bench: up to sitting height
--   local roof = Seats.find(triangles, { lowest = 4, most = 2, front = 1 })         -- a roof
--   -- each seat: { x, y, z } in the same measure as the triangles. crowd:sit(person, x, z, y, 8)
export type Corner = { X: number, Y: number, Z: number } | Vector3
export type Triangle = { a: any, b: any, c: any }
export type Options = {
	lowest: number?, highest: number?, -- only tops between these heights
	most: number?, -- how many seats at most (4)
	apart: number?, -- between two (1.2)
	room: number?, -- a flat patch of half this width is needed around a seat (0.4)
	grid: number?, -- how fine it is looked (0.25)
	front: number?, -- which way is the front: -1 = towards -Z (the default), 1 = towards +Z
}
export type Seat = { x: number, y: number, z: number }

local Seats = {}

-- The highest point of every triangle above x, z, and whether it is flat there. nil: nothing above this spot.
local function top(list: { Triangle }, x: number, z: number): (number?, boolean)
	local best: number?, flat = nil, false
	for _, t in list do
		local a, b, c = t.a, t.b, t.c
		local d = (b.Z - c.Z) * (a.X - c.X) + (c.X - b.X) * (a.Z - c.Z)
		if math.abs(d) < 1e-9 then
			continue -- seen from above it is a line: an upright wall
		end
		local u = ((b.Z - c.Z) * (x - c.X) + (c.X - b.X) * (z - c.Z)) / d
		local v = ((c.Z - a.Z) * (x - c.X) + (a.X - c.X) * (z - c.Z)) / d
		local w = 1 - u - v
		if u >= -1e-6 and v >= -1e-6 and w >= -1e-6 then
			local y = u * a.Y + v * b.Y + w * c.Y
			if not best or y > best then
				-- flat: the three corners are almost at one height for their width
				local rise = math.max(a.Y, b.Y, c.Y) - math.min(a.Y, b.Y, c.Y)
				best, flat = y, rise < 0.15
			end
		end
	end
	return best, flat
end

function Seats.find(triangles: { Triangle }, o: Options?): { Seat }
	local with: Options = o or {}
	local lowest, highest = with.lowest or -math.huge, with.highest or math.huge
	local most, apart, room, grid = with.most or 4, with.apart or 1.2, with.room or 0.4, with.grid or 0.25
	local front = with.front or -1
	if #triangles == 0 then
		return {}
	end
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, t in triangles do
		for _, p in { t.a, t.b, t.c } do
			x0, x1, z0, z1 = math.min(x0, p.X), math.max(x1, p.X), math.min(z0, p.Z), math.max(z1, p.Z)
		end
	end
	local spots: { Seat } = {}
	for x = x0 + room, x1 - room + 1e-6, grid do
		for z = z0 + room, z1 - room + 1e-6, grid do
			local y, flat = top(triangles, x, z)
			if y and flat and y >= lowest and y <= highest then
				local free = true
				for _, side in { { room, 0 }, { -room, 0 }, { 0, room }, { 0, -room } } do
					local near = top(triangles, x + side[1] * 0.999, z + side[2] * 0.999)
					if not near or math.abs(near - y) > 0.15 then
						free = false
						break
					end
				end
				if free then
					table.insert(spots, { x = x, y = y, z = z })
				end
			end
		end
	end
	local middle = (x0 + x1) / 2
	table.sort(spots, function(a, b)
		if math.abs(a.z - b.z) > 1e-6 then
			return a.z * front > b.z * front -- the front first
		end
		return math.abs(a.x - middle) < math.abs(b.x - middle)
	end)
	local out: { Seat } = {}
	for _, spot in spots do
		if #out >= most then
			break
		end
		local free = true
		for _, seat in out do
			if (seat.x - spot.x) ^ 2 + (seat.z - spot.z) ^ 2 < apart * apart then
				free = false
				break
			end
		end
		if free then
			table.insert(out, spot)
		end
	end
	return out
end

-- A seat of a shape that stands at x, z, turned by `turn` (radians about +Y): where it is in the world.
function Seats.at(seat: Seat, x: number, z: number, turn: number): (number, number, number)
	local c, s = math.cos(turn), math.sin(turn)
	return x + seat.x * c + seat.z * s, seat.y, z - seat.x * s + seat.z * c
end

return Seats
