--!strict
-- Places.luau: where he can stand on the screen so that nothing is covered. Pure, no Roblox: a box is { left, top, right, bottom } in pixels.
--   Places.find({ w, h, figure = { w, h }, bubble = { w, h }, target?, taken = { box }, soft?, home? }) -> spot?
--     target: what he speaks of: he stands as near to it as he can, on its own ground line, and never on it      home: { x, y } without a target: he stands as near to this as he can
--     reach: pixels from his side to the target at the most: he is drawn smaller before he stands farther away
--     taken: never on these       soft: rather not on these (the room of the left thumb)       signs: words in the world, still less with what he says
--     spot: { x, y = his feet, figure = box, bubble = box, side = where the bubble is: "left" "right" "top", looks = where the target is from him: "left" "right", scale }      nil: there is no room, not even for a smaller one
--   Places.words({ head = { x, y }, half, w, h, screen = { w, h }, strip?, taken, was? }) -> { side, low, box, ok }     the words of somebody in the world (his head is there, he is 2 * half wide): over his head (side 0), or beside him (1: at his right, -1), `low` pixels lower; the first that is free, `was` (the last one) before all others. strip: down to there the screen is not his
--   Places.free(box, taken, edge?) -> boolean     touches none of them (with a small distance)
--     gap: pixels from him to his words, the room of its point
--     stay: { x, y } only this place for his feet is asked for (he is there and his words change), at full size
-- The bubble is asked for together with him, so it never opens over something later on. Smaller figures are tried when the full one does not fit (SCALES).
export type Box = { number }
export type Spot = { x: number, y: number, figure: Box, bubble: Box, side: string, looks: string, scale: number }
local Places = { EDGE = 6, ROOM = 13, GRID = 14, SCALES = { 1, 0.82, 0.66 }, MORE = { 0.58, 0.5, 0.44, 0.39, 0.34 } } -- MORE: for one that is large (300 pixels and more)

function Places.free(box: Box, taken: { Box }, edge: number?): boolean
	local e = edge or Places.EDGE
	for _, o in taken do
		if box[1] < o[3] + e and o[1] - e < box[3] and box[2] < o[4] + e and o[2] - e < box[4] then
			return false
		end
	end
	return true
end
local OVER, GAP = 14, 6 -- pixels: from his head to the words over it, from his side to those beside him
function Places.words(o: any): any
	local forced = math.max(0, (o.strip or 0) + 8 - (o.head[2] - OVER - o.h)) -- so far down, or the card lies on them
	local first = if o.head[1] < o.screen[1] / 2 then 1 else -1 -- where there is more room
	local list = {}
	local function add(side: number, low: number)
		local x, y = o.head[1] + side * (o.half + GAP + o.w / 2), o.head[2] - OVER + low
		table.insert(list, { side = side, low = low, box = { x - o.w / 2, y - o.h, x + o.w / 2, y } })
	end
	if forced <= (if o.was == 0 then 8 else 0) then
		add(0, forced)
	end
	local beside = math.max(forced, OVER + o.h * 0.6)
	add(first, beside)
	add(-first, beside)
	local function ok(one: any, edge: number): boolean
		return one.box[1] >= 0 and one.box[3] <= o.screen[1] and one.box[4] <= o.screen[2] and Places.free(one.box, o.taken, edge)
	end
	for _, one in list do
		if o.was and one.side == o.was and ok(one, 0) then -- no to and fro at an edge
			one.ok = true
			return one
		end
	end
	for _, one in list do
		if ok(one, Places.EDGE) then
			one.ok = true
			return one
		end
	end
	list[1].ok = false
	return list[1]
end
function Places.apart(a: Box, b: Box): number -- pixels between two boxes
	local dx, dy = math.max(a[1] - b[3], b[1] - a[3], 0), math.max(a[2] - b[4], b[2] - a[4], 0)
	return math.sqrt(dx * dx + dy * dy)
end
function Places.covers(box: Box, others: { Box }): number -- how much of the box lies on them, 0 to 1
	local part = 0
	for _, o in others do
		part += math.max(0, math.min(box[3], o[3]) - math.max(box[1], o[1])) * math.max(0, math.min(box[4], o[4]) - math.max(box[2], o[2]))
	end
	return math.min(1, part / math.max(1, (box[3] - box[1]) * (box[4] - box[2])))
end

local function try(o: any, scale: number, taken: { Box }): Spot?
	local e = Places.EDGE
	local fw, fh, bw, bh = o.figure[1] * scale, o.figure[2] * scale, o.bubble[1], o.bubble[2]
	local target: Box?, gap = o.target, o.gap or 8
	local soft: { Box }, signs: { Box } = o.soft or {}, o.signs or {}
	local home = o.home or { fw / 2 + e, o.h - e }
	local best: Spot?, least = nil, math.huge

	local function at(x: number, y: number) -- his feet
		local me = { x - fw / 2, y - fh, x + fw / 2, y }
		if me[1] < e or me[2] < e or me[3] > o.w - e or me[4] > o.h - 2 then
			return
		end
		local cost, looks = 0, "right"
		if target then
			local dx = math.max(target[1] - me[3], me[1] - target[3], 0)
			local dy = math.max(target[2] - me[4], me[2] - target[4], 0)
			local far = math.sqrt(dx * dx + dy * dy)
			if far > (o.reach or math.huge) then
				return
			end
			cost = far + math.abs(y - target[4]) * 0.3 + (if dx == 0 then 24 else 0) -- beside is better than over or under it
			looks = if (target[1] + target[3]) / 2 >= x then "right" else "left"
		else
			cost = math.sqrt((x - home[1]) ^ 2 + (y - home[2]) ^ 2)
			looks = if x < o.w / 2 then "right" else "left"
		end
		if cost >= least or not Places.free(me, taken) then
			return
		end
		cost += Places.covers(me, soft) * 160 + Places.covers(me, signs) * 160
		if cost >= least then
			return
		end
		local top = me[2] + math.max(fh * 0.04, fh * 0.22 - bh * 0.4) -- beside his head, also where he is large
		local options = { -- away from what he looks at, over him, before him
			{ side = if looks == "right" then "left" else "right", more = 0 }, { side = "top", more = 8 }, { side = looks, more = 26 },
		}
		for _, option in options do
			local box: Box
			if option.side == "top" then
				local l = math.clamp(x - bw / 2, e, math.max(e, o.w - e - bw))
				box = { l, me[2] - gap - 2 - bh, l + bw, me[2] - gap - 2 }
			elseif option.side == "left" then
				box = { me[1] - gap - bw, top, me[1] - gap, top + bh }
			else
				box = { me[3] + gap, top, me[3] + gap + bw, top + bh }
			end
			local all = cost + option.more + Places.covers(box, soft) * 60 + Places.covers(box, signs) * 260
			if all < least and box[1] >= e and box[2] >= e and box[3] <= o.w - e and box[4] <= o.h - e and Places.free(box, taken) then
				best, least = { x = x, y = y, figure = me, bubble = box, side = option.side, looks = looks, scale = scale }, all
			end
		end
	end

	if o.stay then
		at(o.stay[1], o.stay[2])
		return best
	elseif target then -- right beside it first: what is found there makes the rest of the search short
		local l, r = target[1] - e - 2 - fw / 2, target[3] + e + 2 + fw / 2
		for _, y in { target[4], math.min(o.h - 3, target[4] + fh * 0.2), target[2] + fh, (target[2] + target[4] + fh) / 2 } do
			at(l, y)
			at(r, y)
		end
		at((target[1] + target[3]) / 2, target[2] - e - 2)
	else
		at(home[1], home[2])
	end
	local y, from, to, high = o.h - 3, fw / 2 + e, o.w, 0
	if target and o.reach then -- only the part of the screen that counts
		y, high = math.min(y, target[4] + o.reach + fh), target[2] - o.reach - fh
		from, to = math.max(from, target[1] - o.reach - fw), math.min(to, target[3] + o.reach + fw)
	end
	while y - fh > math.max(0, high) do
		local x = from
		while x + fw / 2 < to do
			at(x, y)
			x += Places.GRID
		end
		y -= Places.GRID
	end
	return best
end

function Places.find(o: any): Spot?
	local taken: { Box } = table.clone(o.taken)
	if o.target then
		local t, room = o.target, Places.ROOM - Places.EDGE
		table.insert(taken, { t[1] - room, t[2] - room, t[3] + room, t[4] + room })
	end
	local scales: { number } = if o.stay then { 1 } else Places.SCALES
	if o.reach and o.target and not o.stay then
		scales = { 1, 0.9, 0.82, 0.74, 0.66, 0.58, 0.5 }
	end
	for _, scale in scales do
		local spot = try(o, scale, taken)
		if spot then
			return spot
		end
	end
	if not o.stay and not o.reach and o.figure[2] >= 300 then
		for _, scale in Places.MORE do
			local spot = try(o, scale, taken)
			if spot then
				return spot
			end
		end
	end
	return nil
end
return Places
