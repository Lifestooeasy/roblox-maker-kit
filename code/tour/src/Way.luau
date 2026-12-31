--!strict
-- Way.luau: a line through points in the world, and what he who runs ahead on it does. Pure: it only needs values that can be added, multiplied and have a Magnitude and a Dot (Vector3).
--   local way = Way.new({ point, ... })     way:at(s) -> point, s studs from its beginning     way:near(point) -> s     way.long
--   Way.join(points, at) -> way, s     from where he stands     Way.begin(points, at) -> point?     where he comes to them
--   local brain = Way.brain()     brain:step(dt, gap, left, togo) -> mode
--     gap: studs from him to the one who plays     left: studs he still has to go     togo: studs from the one who plays to the goal
--     "run"    on along the way      "wait"  he is AHEAD studs in front: he stops, turns round, waves, until one is nearer than NEAR
--     "there"  he stands at the goal      "with"  one went elsewhere for LATER seconds: he comes along and stays near, until one goes toward the goal again or RESTS seconds are over
local Way = { AHEAD = 18, NEAR = 12, CLOSE = 0.6, SIDE = 5, HIDDEN = 1.5, LOST = 40, LATER = 4, TIRED = 14, RESTS = 10, OFF = 3 }
Way.__index = Way
local Brain = {}
Brain.__index = Brain

function Way.new(points: { any }): any
	assert(#points >= 1, "a way has at least one point")
	local sums, long = { 0 }, 0
	for i = 2, #points do
		long += (points[i] - points[i - 1]).Magnitude
		sums[i] = long
	end
	return setmetatable({ points = points, sums = sums, long = long }, Way)
end
function Way.at(self: any, s: number): any
	local p, sums = self.points, self.sums
	for i = 2, #p do
		if s <= sums[i] then
			local whole = sums[i] - sums[i - 1]
			return if whole < 1e-4 then p[i] else p[i - 1] + (p[i] - p[i - 1]) * math.clamp((s - sums[i - 1]) / whole, 0, 1)
		end
	end
	return p[#p]
end
function Way.near(self: any, point: any): number
	local p, best, least = self.points, 0, math.huge
	for i = 1, #p do
		local d = (point - p[i]).Magnitude
		if d < least then
			best, least = self.sums[i], d
		end
		if i > 1 then
			local side = p[i] - p[i - 1]
			local whole = side.Magnitude
			if whole > 1e-4 then
				local u = math.clamp((point - p[i - 1]):Dot(side) / (whole * whole), 0, 1)
				local off = (point - (p[i - 1] + side * u)).Magnitude
				if off < least then
					best, least = self.sums[i - 1] + whole * u, off
				end
			end
		end
	end
	return best
end

function Way.join(points: { any }, at: any): (any, number) -- the line from where he stands now, and how far along it that is. A line may begin some way off (only the corners that are still ahead): then he runs to it, he does not jump
	local way = Way.new(points)
	local s = way:near(at)
	local on = way:at(s)
	if (on - at).Magnitude <= Way.OFF then
		return way, s
	end
	local rest = { at, on }
	for i = 1, #points do
		if way.sums[i] > s + 1e-3 then
			table.insert(rest, points[i])
		end
	end
	return Way.new(rest), 0
end
function Way.begin(points: { any }, at: any): any? -- where on the line he comes to whoever stands at `at`: a little ahead of them; nil: the line is not where they are
	local way = Way.new(points)
	local first = way:at(math.min(way.long, way:near(at) + 7))
	return if (first - at).Magnitude <= Way.NEAR then first else nil
end

function Way.brain(): any
	return setmetatable({ mode = "run", since = 0, gone = 0, from = 0, unseen = 0 }, Brain)
end
function Brain.step(self: any, dt: number, gap: number, left: number, togo: number, sight: any?): string -- sight: { here, next }: is he in the picture where he stands, and would he be a little farther on
	local mode = self.mode
	self.since += dt
	self.gone = if gap > Way.LOST then self.gone + dt else 0
	self.unseen = if sight and not sight.here and gap > Way.SIDE then self.unseen + dt else 0
	local edge = sight ~= nil and sight.here and not sight.next and gap > Way.SIDE -- one step more and he is out of the picture
	local to = mode
	if mode == "with" then
		if togo < self.from - 4 or self.since > Way.RESTS then
			to = "run"
		end
		self.from = math.max(self.from, togo) -- went farther away: from there it counts
	elseif self.unseen > Way.HIDDEN or self.gone > Way.LATER or mode == "wait" and self.since > Way.TIRED then
		to = "with"
		self.from = togo
	elseif left <= 0.05 then
		to = "there"
	elseif mode == "wait" then
		to = if gap < Way.NEAR and not edge then "run" else "wait"
	else
		to = if gap >= Way.AHEAD or edge then "wait" else "run"
	end
	if to ~= mode then
		self.mode, self.since, self.gone, self.unseen = to, 0, 0, 0
	end
	return self.mode
end
return Way
