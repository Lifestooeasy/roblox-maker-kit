--!strict
-- Walls.luau: a house in the hand clicks wall to wall to one that stands. No Roblox.
--   * Best places first: fronts in line, backs in line, the corner between two houses. Else anywhere along the wall.
--   * It turns by itself so that the walls lie flat on each other, by the shortest way.
--   * A hand is never still. Give back the place it had (`last`), and the house stays there until the hand clearly wants another one.
--
--   local spot = Walls.click(standing, x, z, turn, wide, deep, spot)          every frame; nil: no wall near, it stands where the hand is
--   standing: { { x, z, turn, wide, deep } }, WITHOUT the one in the hand     spot: { x, z, turn, more }
--   Walls.click(..., spot, function(x, z, turn) return true end)              your own rules: on the land, not in the street
--   Walls.shared(standing, x, z, turn, wide, deep)  -> { { x, z, turn, long } }     the walls it shares now: draw a light there
--   Walls.hits(a, b)                                                          do two houses overlap? To touch is allowed
-- Turn in radians, as CFrame.Angles(0, turn, 0) does it. The front of a house is -Z.
local Walls = {}
Walls.GAP = 0 -- studs left between two walls
Walls.REACH = 4 -- so far it jumps to a wall
Walls.STAY = 1.5 -- a hand that shakes by a third of this moves nothing. So much nearer another place must be before it leaves the one it has; and so much longer is the reach of the one it has
Walls.LEAN = math.rad(45) -- so far it turns by itself. Small (2 degrees): a house that was set askew stays askew
Walls.SHARE = 2 -- studs of wall two houses share at least
Walls.STEP = 1 -- studs: along a wall it moves in steps

export type Piece = { x: number, z: number, turn: number, wide: number, deep: number }
export type Spot = { x: number, z: number, turn: number, more: number }
export type Line = { x: number, z: number, turn: number, long: number }

local QUARTER = math.pi / 2
local EASE = 0.01 -- so much may two overlap: only for what is lost in counting

-- x, z seen from a piece: how far to its right, how far behind its middle; and back again
local function to(p: any, x: number, z: number): (number, number)
	local c, s, dx, dz = math.cos(p.turn), math.sin(p.turn), x - p.x, z - p.z
	return dx * c - dz * s, dx * s + dz * c
end
local function from(p: any, u: number, v: number): (number, number)
	local c, s = math.cos(p.turn), math.sin(p.turn)
	return p.x + u * c + v * s, p.z - u * s + v * c
end
local function between(a: number, b: number): number -- the angle from one turn to another, the short way
	return math.abs((a - b + math.pi) % (2 * math.pi) - math.pi)
end

function Walls.hits(a: Piece, b: Piece): boolean
	local c, s = math.abs(math.cos(a.turn - b.turn)), math.abs(math.sin(a.turn - b.turn))
	local u, v = to(a, b.x, b.z)
	local p, q = to(b, a.x, a.z)
	return math.abs(u) < (a.wide + b.wide * c + b.deep * s) / 2 - EASE
		and math.abs(v) < (a.deep + b.wide * s + b.deep * c) / 2 - EASE
		and math.abs(p) < (b.wide + a.wide * c + a.deep * s) / 2 - EASE
		and math.abs(q) < (b.deep + a.wide * s + a.deep * c) / 2 - EASE
end

function Walls.shared(standing: { Piece }, x: number, z: number, turn: number, wide: number, deep: number): { Line }
	local me, out = { x = x, z = z, turn = turn, wide = wide, deep = deep }, {}
	for _, b in standing do
		local c = math.abs(math.cos(b.turn - turn))
		if c < 0.9998 and c > 0.02 then
			continue -- askew: only a corner can touch
		end
		local u, v = to(me, b.x, b.z)
		local w, d = (if c > 0.5 then b.wide else b.deep) / 2, (if c > 0.5 then b.deep else b.wide) / 2
		for axis = 1, 2 do -- 1: left and right, 2: before and behind
			local n, along, mine, its, half, other = u, v, wide / 2, w, deep / 2, d
			if axis == 2 then
				n, along, mine, its, half, other = v, u, deep / 2, d, wide / 2, w
			end
			local gap = math.abs(n) - mine - its
			local first, last = math.max(-half, along - other), math.min(half, along + other)
			if gap > -0.1 and gap <= Walls.GAP + 0.1 and last - first >= Walls.SHARE - EASE then
				local across, middle = (if n > 0 then 1 else -1) * (mine + gap / 2), (first + last) / 2
				local px, pz = from(me, if axis == 1 then across else middle, if axis == 1 then middle else across)
				table.insert(out, { x = px, z = pz, turn = if axis == 1 then turn else turn + QUARTER, long = last - first })
			end
		end
	end
	return out
end

function Walls.click(standing: { Piece }, x: number, z: number, turn: number, wide: number, deep: number, last: Spot?, may: ((number, number, number) -> boolean)?): Spot?
	local near: { Piece } = {}
	for _, b in standing do
		local r = (math.sqrt(b.wide * b.wide + b.deep * b.deep) + math.sqrt(wide * wide + deep * deep)) / 2 + (Walls.REACH + Walls.STAY) * 2
		if (b.x - x) ^ 2 + (b.z - z) ^ 2 < r * r then
			table.insert(near, b)
		end
	end
	local function free(s: Spot): boolean
		local me = { x = s.x, z = s.z, turn = s.turn, wide = wide, deep = deep }
		for _, b in near do
			if Walls.hits(me, b) then
				return false
			end
		end
		return not may or may(s.x, s.z, s.turn)
	end
	local function far(s: Spot): number
		return math.sqrt((s.x - x) ^ 2 + (s.z - z) ^ 2)
	end

	local list: { Spot } = {}
	for _, b in near do
		local pu, pv = to(b, x, z)
		local quarter = math.floor((turn - b.turn) / QUARTER + 0.5)
		local straight = b.turn + quarter * QUARTER
		if between(turn, straight) > Walls.LEAN + 1e-6 then
			continue
		end
		local w, d = wide / 2, deep / 2
		if quarter % 2 == 1 then
			w, d = d, w
		end
		for axis = 1, 2 do
			-- n: away from the wall, a: along it. For the hand (pn, pa), the half of the standing one (bn, ba), the half of mine (hn, ha)
			local pn, pa, bn, ba, hn, ha = pu, pv, b.wide / 2, b.deep / 2, w, d
			if axis == 2 then
				pn, pa, bn, ba, hn, ha = pv, pu, b.deep / 2, b.wide / 2, d, w
			end
			for way = -1, 1, 2 do
				local n = way * (bn + Walls.GAP + hn)
				if math.abs(n - pn) > Walls.REACH then
					continue
				end
				local function try(a: number, more: number)
					if ba + ha - math.abs(a) >= Walls.SHARE - EASE then
						local sx, sz = from(b, if axis == 1 then n else a, if axis == 1 then a else n)
						local s: Spot = { x = sx, z = sz, turn = straight % (2 * math.pi), more = more }
						if far(s) <= Walls.REACH then
							table.insert(list, s)
						end
					end
				end
				try(ha - ba, 0) -- the fronts in line (-Z); before and behind it: the left corners
				try(ba - ha, if axis == 1 then 0.5 else 0) -- the backs in line; the right corners
				local most = ba + ha - Walls.SHARE
				if most >= 0 then
					try(math.clamp(math.floor((pa - ha + ba) / Walls.STEP + 0.5) * Walls.STEP + ha - ba, -most, most), Walls.REACH) -- anywhere along it, when no better place is in reach
				end
				for _, o in near do -- the corner: it touches a second one too
					local c = math.abs(math.cos(o.turn - b.turn))
					if o ~= b and (c > 0.9998 or c < 0.02) then
						local ou, ov = to(b, o.x, o.z)
						local ow, od = (if c > 0.5 then o.wide else o.deep) / 2, (if c > 0.5 then o.deep else o.wide) / 2
						local on, oa, ohn, oha = ou, ov, ow, od
						if axis == 2 then
							on, oa, ohn, oha = ov, ou, od, ow
						end
						if math.abs(on - n) <= ohn + hn - Walls.SHARE then
							try(oa - oha - Walls.GAP - ha, 0)
							try(oa + oha + Walls.GAP + ha, 0)
						end
					end
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return far(a) + a.more < far(b) + b.more
	end)
	local best: Spot? = nil
	for _, s in list do
		if free(s) then
			best = s
			break
		end
	end
	-- The place it has: it keeps it while it is still good, and no other one is clearly better.
	if last and far(last) <= Walls.REACH + Walls.STAY and between(turn, last.turn) <= Walls.LEAN + math.rad(4) then
		if (not best or far(last) + last.more <= far(best) + best.more + Walls.STAY) and #Walls.shared(near, last.x, last.z, last.turn, wide, deep) > 0 and free(last) then
			return last
		end
	end
	return best
end

return Walls
