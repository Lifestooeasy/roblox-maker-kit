--!strict
-- Ways.luau: a graph of ways: points with x, z, and edges between them with a length and a kind (pavement, crossing, path, lane ...). Plain Luau, no Roblox.
-- For people and for cars: each kind of traffic has a router of its own that knows which kinds it may use. An edge can be one-way.
-- The graph can change at any time; `version` goes up with every change, and the routers begin afresh.
--
--   local ways = Ways.new()
--   local road = ways:path({ { 0, 0 }, { 40, 0 }, { 60, 25 } }, { kind = "pavement" })      any shape; ends that touch another way are joined to it
--   local door = ways:dock(22, 5, { pavement = 1 }, 20)                                      the point of the graph in front of a door
--   local router = Ways.router(ways, { pavement = 1, crossing = 1.5, path = 1 })             cost of a stud, by kind; what is not named is not used
--   local edge = router:step(from, door)                                                     which edge to take next
--   ways:cut(road)
export type Edge = { a: number, b: number, long: number, kind: string, one: boolean, road: number, wide: number? } -- one: only from a to b
export type Point = { x: number, z: number, edges: { Edge }, doors: number, split: boolean } -- split: it only came about because a door or another way was joined here
export type Kinds = { [string]: number }
export type More = { kind: string?, one: boolean?, wide: number?, snap: number? }

local Ways = {}
Ways.__index = Ways
export type Ways = typeof(setmetatable({} :: { points: { [number]: Point }, roads: { [number]: { Edge } }, version: number, last: number, lastRoad: number }, Ways))

function Ways.new(): Ways
	return setmetatable({ points = {}, roads = {}, version = 0, last = 0, lastRoad = 0 }, Ways) :: any
end
-- The other end, if one may go there from here.
function Ways.other(edge: Edge, from: number): number?
	return if edge.a == from then edge.b elseif edge.b == from and not edge.one then edge.a else nil
end

-- BUILDING -----------------------------------------------------------------------------------------------------------------------------
function Ways.point(self: Ways, x: number, z: number): number
	self.last += 1
	self.points[self.last] = { x = x, z = z, edges = {}, doors = 0, split = false }
	self.version += 1
	return self.last
end
local function link(self: Ways, a: number, b: number, like: { kind: string, one: boolean, wide: number?, road: number }): Edge
	local p, q = self.points[a], self.points[b]
	local edge: Edge = { a = a, b = b, long = math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2), kind = like.kind, one = like.one, road = like.road, wide = like.wide }
	table.insert(p.edges, edge)
	table.insert(q.edges, edge)
	local road = self.roads[like.road] or {}
	self.roads[like.road] = road
	table.insert(road, edge)
	self.version += 1
	return edge
end
local function unlink(self: Ways, edge: Edge)
	for _, list in { self.points[edge.a].edges, self.points[edge.b].edges, self.roads[edge.road] } do
		local i = table.find(list, edge)
		if i then
			table.remove(list, i)
		end
	end
	self.version += 1
end
-- Joins two points. Returns the number of the road, for cut().
function Ways.join(self: Ways, a: number, b: number, o: More?): number
	assert(self.points[a] and self.points[b] and a ~= b, "join needs two different points that exist")
	local with: More = o or {}
	self.lastRoad += 1
	link(self, a, b, { kind = with.kind or "path", one = with.one == true, wide = with.wide, road = self.lastRoad })
	return self.lastRoad
end
-- The nearest place on any edge of these kinds: the edge, x, z, how far away. nil if there is none.
function Ways.nearest(self: Ways, x: number, z: number, kinds: Kinds?): (Edge?, number, number, number)
	local best: Edge?, bx, bz, least = nil, x, z, math.huge
	for _, road in self.roads do
		for _, edge in road do
			if kinds and not kinds[edge.kind] then
				continue
			end
			local p, q = self.points[edge.a], self.points[edge.b]
			local dx, dz = q.x - p.x, q.z - p.z
			local k = if edge.long > 0 then math.clamp(((x - p.x) * dx + (z - p.z) * dz) / (edge.long * edge.long), 0, 1) else 0
			local ex, ez = p.x + dx * k, p.z + dz * k
			local far = (ex - x) ^ 2 + (ez - z) ^ 2
			if far < least then
				best, bx, bz, least = edge, ex, ez, far
			end
		end
	end
	return best, bx, bz, math.sqrt(least)
end
-- The point of the graph next to x, z; an edge is split if need be. nil: nothing of these kinds within reach.
local function touch(self: Ways, x: number, z: number, kinds: Kinds?, reach: number): number?
	local edge, ex, ez, far = self:nearest(x, z, kinds)
	if not edge or far > reach then
		return nil
	end
	for _, n in { edge.a, edge.b } do
		local p = self.points[n]
		if (p.x - ex) ^ 2 + (p.z - ez) ^ 2 < 0.25 then
			return n
		end
	end
	local n = self:point(ex, ez)
	self.points[n].split = true
	unlink(self, edge)
	link(self, edge.a, n, edge)
	link(self, n, edge.b, edge)
	return n
end
-- A point that nobody needs any more goes, and the two halves of the edge become one again.
local function tidy(self: Ways, n: number)
	local p = self.points[n]
	if not p or not p.split or p.doors > 0 then
		return
	end
	if #p.edges == 0 then
		self.points[n] = nil
		self.version += 1
	elseif #p.edges == 2 and p.edges[1].road == p.edges[2].road then
		local first, second = p.edges[1], p.edges[2]
		if first.b ~= n then
			first, second = second, first
		end
		if first.b == n and second.a == n and first.a ~= second.b then
			unlink(self, first)
			unlink(self, second)
			link(self, first.a, second.b, first)
			self.points[n] = nil
		end
	end
end
-- A door at x, z: returns the point of the graph in front of it. Give it back with undock() when the building goes.
function Ways.dock(self: Ways, x: number, z: number, kinds: Kinds?, reach: number?): number?
	local n = touch(self, x, z, kinds, reach or 20)
	if n then
		self.points[n].doors += 1
	end
	return n
end
function Ways.undock(self: Ways, n: number)
	local p = self.points[n]
	if p then
		p.doors = math.max(0, p.doors - 1)
		tidy(self, n)
	end
end
-- A way of any shape through these points { { x, z }, ... }, in this direction if it is one-way. Where a point touches a way that is there already (within `snap`,
-- 1 stud), they are joined. Two ways that only cross are not: give them a point there. Returns the number of the road.
function Ways.path(self: Ways, list: { { number } }, o: More?): number
	assert(#list >= 2, "a path needs two points")
	local with: More = o or {}
	local numbers = {}
	for i, at in list do
		numbers[i] = touch(self, at[1], at[2], nil, with.snap or 1) or self:point(at[1], at[2])
	end
	self.lastRoad += 1
	for i = 2, #numbers do
		if numbers[i] ~= numbers[i - 1] then
			link(self, numbers[i - 1], numbers[i], { kind = with.kind or "path", one = with.one == true, wide = with.wide, road = self.lastRoad })
		end
	end
	return self.lastRoad
end
-- A road goes, with all its pieces.
function Ways.cut(self: Ways, road: number)
	local ends = {}
	for _, edge in table.clone(self.roads[road] or {}) :: { Edge } do
		unlink(self, edge)
		ends[edge.a], ends[edge.b] = true, true
	end
	self.roads[road] = nil
	for n in ends do
		tidy(self, n)
	end
end
-- One of many shapes: a grid of points `apart` studs from one to the next, the first at x, z. open(column, row) = false leaves one out (a pond, a house).
-- Second: the points by "column,row".
function Ways.grid(columns: number, rows: number, apart: number, x: number?, z: number?, open: ((number, number) -> boolean)?, o: More?): (Ways, { [string]: number })
	local ways, at = Ways.new(), {} :: { [string]: number }
	for r = 1, rows do
		for c = 1, columns do
			if not open or open(c, r) then
				local n = ways:point((x or 0) + (c - 1) * apart, (z or 0) + (r - 1) * apart)
				at[`{c},{r}`] = n
				for _, key in { `{c - 1},{r}`, `{c},{r - 1}` } do
					if at[key] then
						ways:join(at[key], n, o)
					end
				end
			end
		end
	end
	return ways, at
end

-- BUILDINGS OF ANY SIZE AND TURN ---------------------------------------------------------------------------------------------------------
-- turn: radians around Y, as Roblox turns; at 0 the front looks to -Z.
-- The door in the middle of the front. aside: so many studs to the right, seen from the street.
function Ways.door(x: number, z: number, turn: number, deep: number, aside: number?): (number, number)
	local s, c = math.sin(turn), math.cos(turn)
	return x - s * deep / 2 - c * (aside or 0), z - c * deep / 2 + s * (aside or 0)
end
-- The roads that a building would stand on: cut them, or do not allow the building. room: so many studs around it.
function Ways.under(self: Ways, x: number, z: number, turn: number, wide: number, deep: number, room: number?): { number }
	local s, c = math.sin(turn), math.cos(turn)
	local w, d = wide / 2 + (room or 0), deep / 2 + (room or 0)
	local out = {}
	for number, road in self.roads do
		for _, edge in road do
			local p, q = self.points[edge.a], self.points[edge.b]
			-- both ends as the building sees them, then the part of the edge that lies between its walls
			local px, pz = (p.x - x) * c - (p.z - z) * s, (p.x - x) * s + (p.z - z) * c
			local qx, qz = (q.x - x) * c - (q.z - z) * s, (q.x - x) * s + (q.z - z) * c
			local from, till = 0, 1
			for _, axis in { { px, qx - px, w }, { pz, qz - pz, d } } do
				if math.abs(axis[2]) < 1e-9 then
					if math.abs(axis[1]) >= axis[3] then
						till = -1
					end
				else
					local k1, k2 = (-axis[3] - axis[1]) / axis[2], (axis[3] - axis[1]) / axis[2]
					from, till = math.max(from, math.min(k1, k2)), math.min(till, math.max(k1, k2))
				end
			end
			if from < till then
				table.insert(out, number)
				break
			end
		end
	end
	table.sort(out)
	return out
end

-- FINDING THE WAY ------------------------------------------------------------------------------------------------------------------------
-- For each goal ONE map is worked out: from every point, how far it is and which edge comes next. All who go there share it.
type Map = { edge: { [number]: Edge }, far: { [number]: number } }
local Router = {}
Router.__index = Router
Router.KEEP = 64 -- so many maps are kept; then the oldest goes
export type Router = typeof(setmetatable({} :: { ways: Ways, costs: Kinds, maps: { [number]: Map }, order: { number }, version: number, made: number }, Router))

function Ways.router(ways: Ways, costs: Kinds): Router
	for kind, cost in costs do
		if not (cost > 0) then
			error(`{kind}: a stud must cost more than 0`, 2)
		end
	end
	return setmetatable({ ways = ways, costs = costs, maps = {}, order = {}, version = ways.version, made = 0 }, Router) :: any
end
-- Is the map for this goal there already? If not, step() and far() will work it out, which takes a moment in a large town: do a few in each frame.
function Router.known(self: Router, goal: number): boolean
	return self.version == self.ways.version and self.maps[goal] ~= nil
end
local function map(self: Router, goal: number): Map
	if self.version ~= self.ways.version then
		self.maps, self.order, self.version = {}, {}, self.ways.version
	end
	local there = self.maps[goal]
	if there then
		return there
	end
	local m: Map = { edge = {}, far = { [goal] = 0 } }
	local points, costs, far = self.ways.points, self.costs, m.far
	if points[goal] then
		local open, waits, first = { goal }, { [goal] = true }, 1
		while open[first] do -- backwards, from the goal
			local n = open[first]
			first += 1
			waits[n] = nil
			for _, edge in points[n].edges do
				local cost = costs[edge.kind]
				local from = if edge.b == n then edge.a elseif not edge.one then edge.b else nil
				if cost and from then
					local d = far[n] + edge.long * cost
					if not far[from] or d < far[from] - 1e-6 then
						far[from], m.edge[from] = d, edge
						if not waits[from] then
							waits[from] = true
							table.insert(open, from)
						end
					end
				end
			end
		end
	end
	self.maps[goal] = m
	self.made += 1
	table.insert(self.order, goal)
	if #self.order > Router.KEEP then
		self.maps[table.remove(self.order, 1) :: number] = nil
	end
	return m
end
-- The edge to take from here to get there. nil: arrived, or there is no way.
function Router.step(self: Router, from: number, goal: number): Edge?
	return map(self, goal).edge[from]
end
-- How far it is (studs times cost), or nil if there is no way.
function Router.far(self: Router, from: number, goal: number): number?
	return map(self, goal).far[from]
end
-- May this traffic use the point at all?
function Router.open(self: Router, n: number): boolean
	local p = self.ways.points[n]
	for _, edge in (if p then p.edges else {}) :: { Edge } do
		if self.costs[edge.kind] then
			return true
		end
	end
	return false
end

return Ways
