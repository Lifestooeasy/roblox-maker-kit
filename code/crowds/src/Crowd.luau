--!strict
-- Crowd.luau: the thinking of a crowd of little people. Plain Luau, no Roblox: it runs in a terminal, on a server or on a device.
--   * Each person is one small table: name, shirt, mood, wants, money, where from, where to, last thought.
--   * They walk along a graph of ways (Ways.luau) that may change at any time. Whoever stands on a way that goes finds the nearest one.
--   * Somebody who walks costs nothing on the way: a step from A to B is written down once, and Crowd.where() says where they are at any moment.
--   * Each one thinks about once a second, a few of them in every frame, so there is never a frame in which all think.
--   * The way to a place is worked out once and shared by everybody who goes there; at most two such maps in a frame.
-- The same seed and the same steps give the same crowd.
--
--   local crowd = Crowd.new({ seed = 1, ways = ways, kinds = { pavement = 1, crossing = 1.5 }, wants = { food = 80, fun = 50, rest = 120 } })
--   crowd:place({ id = "snacks", name = "Snack Bar", x = 12, z = -4, turn = 0, gives = { food = 1 }, price = 3, secs = 4 })
--   crowd:join()
--   crowd:step(dt)          every frame
local People = require("./People")
local Ways = require("./Ways")

export type Place = {
	id: any, name: string,
	x: number, z: number, -- its door, or the seat itself. For a building of any size and turn: Ways.door()
	turn: number?, -- where it looks, radians as in Roblox: 0 is to -Z. The queue stands beside the door, along the wall
	gives: { [string]: number }, -- food = 1: whoever has been here is not hungry at all
	inside: boolean?, -- they go in: gone at the door, out again later
	seats: number?, secs: number?, price: number?, -- how many at once (1), how long (4 seconds), what it costs (0)
	high: number?, -- how high one sits (0)
	line: { number }?, longest: number?, -- another direction for the queue, { 1, 0 }; nobody joins a longer one (8)
	smells: number?, pretty: number?, -- so far around, people notice
	only: boolean?, -- a home: only for those who live here
	joy: number?, -- how much better the mood is afterwards (10)
	says: { string }?, -- lines of its own for those who have been here
	kind: string?, -- yours to use
	-- kept by the crowd: who is in it, who waits, the point of the graph at its door (nil: no way leads here) and how far that is
	guests: { Person }?, queue: { Person }?, point: number?, off: number?,
}
export type Person = {
	id: number, name: string, shirt: number, skin: number,
	mood: number, -- 0 cross, 100 happy
	wants: { [string]: number }, -- 0 not at all, 1 very much
	money: number, home: any, -- the id of a place
	doing: string, -- stand, walk, line, use, held, fall
	from: Place?, goal: Place?, at: Place?, -- where from, where to, what is being used or queued for
	thought: string, about: string, since: number,
	cheer: number, look: number, -- jumps until then, and looks there
	leaving: boolean, avoid: { [any]: number }, asked: number, said: number, seat: number,
	node: number, last: number, road: number?, back: boolean, -- the point they walk to or stand at, the one before, the road they are on; back: first back onto a way
	x0: number, z0: number, x1: number, z1: number, t0: number, t1: number, till: number, yaw: number, -- the step that is being walked
	dx: number, dz: number, -- how far beside the middle of a way, -1 to 1
	run: number?, high: number?, pose: any, -- so many times as fast; sitting so high; a CFrame somebody else gives them (Walkers draws it)
}
export type Options = {
	ways: Ways.Ways, seed: number?,
	kinds: { [string]: number }?, -- the kinds of ways they use and what a stud of each costs: { path = 1, pavement = 1, crossing = 1.5 }
	wants: { [string]: number }?, -- how many seconds until somebody wants it very much
	lines: { [string]: { string } }?, -- more lines, or others, by reason
	speed: number?, -- studs a second (4)
	wide: number?, -- how wide a way is if it does not say so itself (1.6)
	gap: number?, -- between two in a queue (1.5)
	far: number?, -- studs: a longer walk is complained about (60)
	reach: number?, -- a door may be so far from the next way (20)
	exit: number?, -- the point where unhappy people leave for good; without it nobody leaves
	money: number?, -- what they bring, about (30)
	gate: ((edge: Ways.Edge, p: Person) -> boolean)?, -- false: wait a moment (a car is coming, the light is red)
	tell: ((what: string, p: Person, more: any) -> ())?, -- "said" about, "paid" coins, "gone", "used" place
}

local Crowd = {}
Crowd.__index = Crowd
Crowd.EVERY = 1 -- seconds between two thoughts of the same person
Crowd.WANT = 0.4 -- from here on they go and look for it
Crowd.MAPS = 2 -- so many new maps of the ways in one frame

export type Crowd = typeof(setmetatable({} :: {
	now: number, people: { Person }, places: { [any]: Place }, list: { Place }, ways: Ways.Ways, router: Ways.Router, version: number,
	wants: { [string]: number }, lines: { [string]: { string } },
	order: { string }, -- the wants by name, so that the same seed always goes the same way
	thinks: number, -- how many have thought so far, for tests and for the curious
	speed: number, wide: number, gap: number, far: number, reach: number, exit: number?, money: number,
	gate: ((Ways.Edge, Person) -> boolean)?, tell: (string, Person, any) -> (),
	owed: number, cursor: number, last: number, state: number, limit: number,
}, Crowd))

-- CHANCE -------------------------------------------------------------------------------------------------------------------------------
local function draw(self: Crowd): number
	self.state = (self.state * 16807) % 2147483647
	return self.state / 2147483647
end
local function one<T>(self: Crowd, list: { T }): T
	return list[math.min(#list, 1 + math.floor(draw(self) * #list))]
end

-- WHERE THEY ARE -----------------------------------------------------------------------------------------------------------------------
-- The only thing the drawing has to ask: x, z at this moment.
function Crowd.where(p: Person, now: number): (number, number)
	if now >= p.t1 then
		return p.x1, p.z1
	elseif now <= p.t0 then
		return p.x0, p.z0
	end
	local k = (now - p.t0) / (p.t1 - p.t0)
	return p.x0 + (p.x1 - p.x0) * k, p.z0 + (p.z1 - p.z0) * k
end
-- inside a building: nothing to draw
function Crowd.hidden(p: Person, now: number): boolean
	return p.doing == "use" and p.at ~= nil and p.at.inside == true and now >= p.t1
end
-- how many are in there now, those on their way through the door not counted
function Crowd.inside(self: Crowd, id: any): number
	local place, count = self.places[id], 0
	for _, p in (if place then place.guests else {}) :: { Person } do
		count += if self.now >= p.t1 then 1 else 0
	end
	return count
end
function Crowd.face(p: Person): string
	return if p.mood >= 66 then "happy" elseif p.mood >= 33 then "calm" else "cross"
end
local function walk(self: Crowd, p: Person, x: number, z: number)
	local now = self.now
	local fromX, fromZ = Crowd.where(p, now)
	local dx, dz = x - fromX, z - fromZ
	local far = math.sqrt(dx * dx + dz * dz)
	p.x0, p.z0, p.x1, p.z1, p.t0 = fromX, fromZ, x, z, now
	p.t1 = now + far / (self.speed * (0.75 + p.mood / 200) * (p.run or 1)) -- whoever is happy walks faster
	p.till = p.t1
	if far > 0.01 then
		p.yaw = math.atan2(-dx, -dz) -- as Roblox turns: 0 looks to -Z
	end
end
local function stand(self: Crowd, p: Person, seconds: number)
	p.doing = "stand"
	p.x0, p.z0 = Crowd.where(p, self.now)
	p.x1, p.z1, p.t0, p.t1 = p.x0, p.z0, self.now, self.now
	p.till = self.now + seconds
end
local function beside(self: Crowd, wide: number?): number
	return (wide or self.wide) * 0.4
end
-- to the point p.node, along `edge` (nil: from a door)
local function to(self: Crowd, p: Person, node: number, edge: Ways.Edge?)
	p.last = p.node
	p.doing, p.node, p.road, p.back = "walk", node, if edge then edge.road else nil, false
	local point, wide = self.ways.points[node], beside(self, if edge then edge.wide else nil)
	walk(self, p, point.x + p.dx * wide, point.z + p.dz * wide)
end
-- Off the ways (their way has gone, or they were put down somewhere): to the nearest one, and on to its better end.
local function rescue(self: Crowd, p: Person)
	local x, z = Crowd.where(p, self.now)
	local edge, ex, ez = self.ways:nearest(x, z, self.router.costs)
	if not edge then -- no ways at all
		return stand(self, p, 2)
	end
	local a, b = self.ways.points[edge.a], self.ways.points[edge.b]
	local toA, toB = (a.x - ex) ^ 2 + (a.z - ez) ^ 2, (b.x - ex) ^ 2 + (b.z - ez) ^ 2
	local goal = p.goal
	if goal and goal.point and self.router:known(goal.point) then
		toA = math.sqrt(toA) + (self.router:far(edge.a, goal.point) or 1e9)
		toB = math.sqrt(toB) + (self.router:far(edge.b, goal.point) or 1e9)
	end
	p.doing, p.node, p.road, p.back = "walk", if edge.one or toB < toA then edge.b else edge.a, edge.road, true
	local wide = beside(self, edge.wide)
	walk(self, p, ex + p.dx * wide, ez + p.dz * wide)
	return
end

-- WHAT THEY SAY ------------------------------------------------------------------------------------------------------------------------
-- about: the reason, a key of the lines ("no:food" falls back to "no"). words: these instead of a line from the list.
function Crowd.say(self: Crowd, p: Person, about: string, place: Place?, words: string?)
	local list = self.lines[about] or self.lines[string.split(about, ":")[1]]
	local line = words or (if list then one(self, list) else about)
	line = string.gsub(line, "{(%w+)}", function(key: string): string
		return if key == "place" then (if place then place.name else "that") else string.split(about, ":")[2] or "something"
	end)
	p.thought, p.about, p.since = line, about, self.now
	self.tell("said", p, about)
end
local function feel(p: Person, more: number)
	p.mood = math.clamp(p.mood + more, 0, 100)
end
-- Something that may be said again and again, but not all the time.
local function mutter(self: Crowd, p: Person, about: string, place: Place?, more: number)
	if self.now >= p.said then
		p.said = self.now + 12 + draw(self) * 10
		feel(p, more)
		Crowd.say(self, p, about, place)
	end
end

-- PLACES -------------------------------------------------------------------------------------------------------------------------------
local function spot(self: Crowd, place: Place, i: number): (number, number) -- where number i of the queue stands, beside the door; 0 = the door itself
	local turn = place.turn or 0
	local way = place.line or { -math.cos(turn), math.sin(turn) }
	return place.x + way[1] * self.gap * i, place.z + way[2] * self.gap * i
end
local function enter(self: Crowd, p: Person, place: Place)
	local price = place.price or 0
	if price > p.money then
		p.avoid[place.id] = self.now + 120
		feel(p, -6)
		Crowd.say(self, p, "broke", place)
		p.leaving = self.exit ~= nil
		p.at, p.goal = nil, nil
		return stand(self, p, 1)
	end
	if price > 0 then
		p.money -= price
		self.tell("paid", p, price)
	end
	local guests, taken = place.guests :: { Person }, {}
	for _, guest in guests do
		taken[guest.seat] = true
	end
	p.seat = 1
	while taken[p.seat] do
		p.seat += 1
	end
	table.insert(guests, p)
	p.doing, p.at, p.goal, p.road = "use", place, nil, nil
	-- seats in the open are side by side
	walk(self, p, spot(self, place, if place.inside then 0 else p.seat - ((place.seats or 1) + 1) / 2))
	p.till = p.t1 + (place.secs or 4) * (0.8 + 0.4 * draw(self))
	return
end
local function forward(self: Crowd, place: Place) -- a seat is free, or somebody has left the queue
	local guests, queue = place.guests :: { Person }, place.queue :: { Person }
	while queue[1] and #guests < (place.seats or 1) do
		enter(self, table.remove(queue, 1) :: Person, place)
	end
	for i, p in queue do
		local till = p.till
		walk(self, p, spot(self, place, i))
		p.till = till -- the patience does not begin again
	end
end
local function leave(self: Crowd, p: Person) -- out of the seat or the queue
	local place = p.at
	p.at = nil
	if place then
		for _, list in { place.guests :: { Person }, place.queue :: { Person } } do
			local i = table.find(list, p)
			if i then
				table.remove(list, i)
			end
		end
		if self.places[place.id] == place then
			forward(self, place)
		end
	end
end
local function out(self: Crowd, p: Person, place: Place) -- from the door back to the way
	if place.point and self.ways.points[place.point] then
		to(self, p, place.point, nil)
	else
		rescue(self, p)
	end
end
-- the point of the graph at its door
local function dock(self: Crowd, place: Place)
	local before = place.point
	local n = self.ways:dock(place.x, place.z, self.router.costs, self.reach)
	place.point, place.off = n, nil
	if n then
		local point = self.ways.points[n]
		place.off = math.sqrt((point.x - place.x) ^ 2 + (point.z - place.z) ^ 2)
	end
	if before then
		self.ways:undock(before)
	end
end
-- The ways have changed since the last frame: doors and people find the nearest one.
local function refresh(self: Crowd)
	local points, router = self.ways.points, self.router
	for _, place in self.list do
		if not place.point or not points[place.point] or not router:open(place.point) or (place.off or 0) > 3 then
			dock(self, place)
		end
	end
	for _, p in self.people do
		if p.doing == "walk" or p.doing == "stand" then
			if not points[p.node] or not router:open(p.node) or (p.road and not self.ways.roads[p.road]) then
				rescue(self, p)
			end
		end
	end
	self.version = self.ways.version
end
-- A new place, or the same id once more: moved, turned, changed. Whoever is inside stays inside.
function Crowd.place(self: Crowd, new: Place): Place
	local place = self.places[new.id]
	if place then
		local guests, queue, point = place.guests, place.queue, place.point
		table.clear(place :: any)
		for key, value in new :: any do
			(place :: any)[key] = value
		end
		place.guests, place.queue, place.point = guests, queue, point
	else
		place = new
		new.guests, new.queue, new.point = {}, {}, nil
		self.places[new.id] = new
		table.insert(self.list, new)
	end
	dock(self, place)
	for _, p in place.guests :: { Person } do
		if Crowd.hidden(p, self.now) then
			p.x0, p.z0 = place.x, place.z
			p.x1, p.z1 = p.x0, p.z0
		else
			local till = p.till
			walk(self, p, spot(self, place, if place.inside then 0 else p.seat - ((place.seats or 1) + 1) / 2))
			p.till = math.max(till, p.t1)
		end
	end
	forward(self, place)
	return place
end
function Crowd.remove(self: Crowd, id: any)
	local place = self.places[id]
	if not place then
		return
	end
	self.places[id] = nil
	table.remove(self.list, table.find(self.list, place) :: number)
	for _, p in self.people do
		if p.at == place then
			leave(self, p)
			out(self, p, place)
		end
		if p.goal == place then
			p.goal = nil
		end
		if p.from == place then
			p.from = nil
		end
	end
	if place.point then
		self.ways:undock(place.point)
	end
end
-- Another graph altogether: a new map. The places stay, everybody walks to the nearest way.
function Crowd.use(self: Crowd, ways: Ways.Ways)
	self.ways, self.router = ways, Ways.router(ways, self.router.costs)
	for _, place in self.list do
		place.point = nil
	end
	for _, p in self.people do
		p.node, p.road = 0, nil
	end
	refresh(self)
end

-- PEOPLE -------------------------------------------------------------------------------------------------------------------------------
-- Somebody comes. o: home (the id of a place: they come out of its door) or point, name, money, mood
function Crowd.join(self: Crowd, o: { point: number?, home: any, name: string?, money: number?, mood: number? }?): Person
	local with: any = o or {}
	local home: Place? = self.places[with.home]
	local node: number? = with.point or self.exit
	if home then
		node = home.point
	elseif not node then
		local numbers = {}
		for n in self.ways.points do
			if self.router:open(n) then
				table.insert(numbers, n)
			end
		end
		table.sort(numbers)
		node = if #numbers > 0 then one(self, numbers) else nil
	end
	self.last += 1
	local wants = {}
	for _, want in self.order do
		wants[want] = 0.6 * draw(self)
	end
	local names = `{one(self, People.FIRST)} {one(self, People.LAST)}`
	local dx, dz = draw(self) * 2 - 1, draw(self) * 2 - 1
	local point = self.ways.points[node or 0]
	local x, z = 0, 0
	if home then
		x, z = home.x, home.z
	elseif point then
		x, z = point.x + dx * beside(self), point.z + dz * beside(self)
	end
	local p: Person = {
		id = self.last, name = with.name or names, shirt = 1 + math.floor(draw(self) * #People.SHIRTS), skin = 1 + math.floor(draw(self) * #People.SKINS),
		mood = with.mood or 60 + draw(self) * 20, wants = wants, money = with.money or math.floor(self.money * (0.6 + 0.8 * draw(self))), home = with.home,
		doing = "stand", from = nil, goal = nil, at = nil, thought = "", about = "", since = self.now, cheer = 0, look = 0, leaving = false, avoid = {},
		asked = self.now, said = self.now + 4 + draw(self) * 10, seat = 1, node = node or 0, last = 0, road = nil, back = false,
		x0 = x, z0 = z, x1 = x, z1 = z, t0 = self.now, t1 = self.now, till = self.now + draw(self) * 2, yaw = draw(self) * 6.28, dx = dx, dz = dz,
	}
	table.insert(self.people, p)
	Crowd.say(self, p, "hello")
	if home and home.inside then -- one after the other they come out
		table.insert(home.guests :: { Person }, p)
		p.doing, p.at, p.till = "use", home, self.now + draw(self) * 10
	end
	return p
end
function Crowd.leave(self: Crowd, p: Person) -- gone for good
	leave(self, p)
	local i = table.find(self.people, p)
	if i then
		self.people[i] = self.people[#self.people]
		table.remove(self.people)
		self.tell("gone", p, nil)
	end
end
function Crowd.find(self: Crowd, id: number): Person?
	for _, p in self.people do
		if p.id == id then
			return p
		end
	end
	return nil
end

-- THINKING -----------------------------------------------------------------------------------------------------------------------------
-- May we ask for the way to this point now? Each new map takes a moment, so only a few in a frame; the others wait a blink.
local function asks(self: Crowd, goal: number): boolean
	if self.router:known(goal) then
		return true
	elseif self.limit <= 0 then
		return false
	end
	self.limit -= 1
	return true
end
-- The place that gives this and costs the least time, the way there and the queue. Second: how far. Third: "found"; "none" there is none; "cut" no way leads
-- there; "avoid" there is one, but it was too dear or too full a moment ago; "later" ask again in a blink.
function Crowd.choose(self: Crowd, p: Person, want: string): (Place?, number, string)
	local three, why, blocked = {} :: { { place: Place, cost: number } }, "none", nil :: Place?
	for _, place in self.list do
		local much = place.gives[want] or 0
		if much <= 0 or (place.only and p.home ~= place.id) then
			continue
		elseif not place.point then
			blocked = place
		elseif (p.avoid[place.id] or 0) > self.now then
			why = "avoid"
		else -- first as the crow flies: only the best three are looked at closely
			local x, z = Crowd.where(p, self.now)
			local queue = #(place.queue :: { Person }) + math.max(0, #(place.guests :: { Person }) + 1 - (place.seats or 1))
			local time = math.sqrt((place.x - x) ^ 2 + (place.z - z) ^ 2) / self.speed + queue * (place.secs or 4) / (place.seats or 1) + 3
			table.insert(three, { place = place, cost = time * (0.7 + 0.6 * draw(self)) / much })
			for i = #three, 2, -1 do
				if three[i].cost < three[i - 1].cost then
					three[i], three[i - 1] = three[i - 1], three[i]
				end
			end
			three[4] = nil
		end
	end
	for _, row in three do
		local point = row.place.point :: number
		if not asks(self, point) then
			return nil, 0, "later"
		end
		local far = self.router:far(p.node, point)
		if far then
			return row.place, far, "found"
		end
		blocked = row.place
	end
	if blocked and why == "none" then
		return blocked, 0, "cut"
	end
	return nil, 0, why
end
local function go(self: Crowd, p: Person, edge: Ways.Edge) -- the next edge
	if self.gate and not self.gate(edge, p) then
		return stand(self, p, 0.4)
	end
	return to(self, p, Ways.other(edge, p.node) :: number, edge)
end
local function stroll(self: Crowd, p: Person) -- anywhere, but not back where they have just come from, unless it is a dead end
	local open: Ways.Edge?, back: Ways.Edge?, count = nil, nil, 0
	for _, edge in self.ways.points[p.node].edges do
		local other = Ways.other(edge, p.node)
		if other and self.router.costs[edge.kind] then
			if other == p.last then
				back = edge
			else
				count += 1
				if draw(self) < 1 / count then
					open = edge
				end
			end
		end
	end
	local edge = open or back
	if not edge or draw(self) < 0.2 then
		return stand(self, p, 1 + draw(self) * 2)
	end
	return go(self, p, edge)
end
local function decide(self: Crowd, p: Person)
	p.run, p.high = nil, nil
	if p.back or not self.ways.points[p.node] then
		if not p.back then
			return rescue(self, p)
		end
		local edge: Ways.Edge? = nil
		for _, e in self.ways.points[p.node].edges do
			edge = if e.road == p.road then e else edge
		end
		return to(self, p, p.node, edge)
	end
	if p.leaving and self.exit then
		if p.node == self.exit then
			return Crowd.leave(self, p)
		elseif not asks(self, self.exit) then
			return stand(self, p, 0.1)
		end
		local edge = self.router:step(p.node, self.exit)
		return if edge then go(self, p, edge) else Crowd.leave(self, p)
	end
	if not p.goal and self.now >= p.asked then
		local most, want = Crowd.WANT, nil
		for _, name in self.order do
			if p.wants[name] > most then
				most, want = p.wants[name], name
			end
		end
		if want then
			local place, far, how = self:choose(p, want)
			if how == "later" then
				return stand(self, p, 0.1)
			elseif how == "found" then
				p.goal = place
				if far > self.far then
					mutter(self, p, "far", place, -4)
				end
			else
				p.asked = self.now + 15 -- looks again in a while
				if how ~= "avoid" then -- "no:food" always means: build something with food; "lost": build a way
					Crowd.say(self, p, if how == "cut" then "lost" else "no:" .. want, place)
					feel(p, -4)
				end
			end
		end
	end
	local goal = p.goal
	if not goal then
		return stroll(self, p)
	elseif not goal.point or p.node ~= goal.point then
		if goal.point and not asks(self, goal.point) then
			return stand(self, p, 0.1)
		end
		local edge = if goal.point then self.router:step(p.node, goal.point) else nil
		if edge then
			return go(self, p, edge)
		end
		p.goal, p.avoid[goal.id] = nil, self.now + 30
		Crowd.say(self, p, "lost", goal)
		feel(p, -4)
		return stand(self, p, 1)
	end
	-- at the door
	local guests, queue = goal.guests :: { Person }, goal.queue :: { Person }
	if #guests < (goal.seats or 1) and #queue == 0 then
		return enter(self, p, goal)
	elseif #queue >= (goal.longest or 8) then
		p.goal, p.avoid[goal.id] = nil, self.now + 40
		Crowd.say(self, p, "line", goal)
		feel(p, -5)
		return stand(self, p, 1)
	end
	table.insert(queue, p)
	p.doing, p.at, p.goal, p.road = "line", goal, nil, nil
	walk(self, p, spot(self, goal, #queue))
	p.till = self.now + 25 + draw(self) * 25 -- so long is the patience
	return
end
local function used(self: Crowd, p: Person, place: Place)
	local main, most = "", 0
	for _, want in self.order do
		local much = place.gives[want] or 0
		if much > most then
			main, most = want, much
		end
		p.wants[want] = math.max(0, p.wants[want] - much)
	end
	p.from = place
	feel(p, place.joy or 10)
	local own = place.says
	Crowd.say(self, p, "love:" .. main, place, if own and #own > 0 then one(self, own) else nil)
	self.tell("used", p, place)
	leave(self, p)
	out(self, p, place)
end
-- One thought. passed: seconds since the last one.
local function think(self: Crowd, p: Person, passed: number)
	self.thinks += 1
	if p.doing == "held" then
		if draw(self) < 0.35 then
			Crowd.say(self, p, "held")
		end
		return
	end
	local worst = 0
	for _, want in self.order do
		p.wants[want] = math.min(1, p.wants[want] + passed / self.wants[want])
		worst = math.max(worst, p.wants[want])
	end
	-- the mood goes slowly back to calm; who has wanted something for long gets cross
	feel(p, if worst >= 0.95 then -0.2 * passed else (60 - p.mood) * 0.01 * passed)
	if self.exit and p.mood <= 3 and not p.leaving then
		p.leaving, p.goal = true, nil
		Crowd.say(self, p, "home")
	end
	if p.doing == "use" or self.now < p.said then
		return
	end
	local x, z = Crowd.where(p, self.now)
	for _, place in self.list do
		local near = place.smells or place.pretty or 0
		if near > 0 and (place.x - x) ^ 2 + (place.z - z) ^ 2 <= near * near then
			return mutter(self, p, if place.smells then "smell" else "pretty", place, if place.smells then -5 else 4)
		end
	end
	if self.now - p.since > 20 then
		mutter(self, p, "idle", nil, 0)
	end
	return
end
-- Every frame. Two parts: whoever has arrived somewhere goes on; and a few of them think.
function Crowd.step(self: Crowd, dt: number)
	self.now += dt
	self.limit = Crowd.MAPS
	local now = self.now
	if self.version ~= self.ways.version then
		refresh(self)
	end
	for i = #self.people, 1, -1 do
		local p = self.people[i]
		if p and now >= p.till and p.doing ~= "held" then
			if p.doing == "use" then
				used(self, p, p.at :: Place)
			elseif p.doing == "line" then
				local place = p.at :: Place
				p.avoid[place.id] = now + 60
				Crowd.say(self, p, "wait", place)
				feel(p, -10)
				leave(self, p)
				out(self, p, place)
			else
				decide(self, p)
			end
		end
	end
	local count = #self.people
	self.owed = math.min(self.owed + dt * count / Crowd.EVERY, count) -- after a hiccup nobody thinks twice
	while self.owed >= 1 do
		self.owed -= 1
		self.cursor = self.cursor % count + 1
		local p = self.people[self.cursor]
		if p then
			think(self, p, Crowd.EVERY)
		end
	end
end

-- PLAYING WITH THEM --------------------------------------------------------------------------------------------------------------------
-- Up in the air. They flail and complain until they are put down.
function Crowd.lift(self: Crowd, p: Person)
	leave(self, p)
	stand(self, p, 0)
	p.doing, p.goal, p.leaving = "held", nil, false
	Crowd.say(self, p, "held")
end
function Crowd.carry(_self: Crowd, p: Person, x: number, z: number)
	p.x0, p.z0, p.x1, p.z1 = x, z, x, z
end
-- Down again. If a door is within `reach` studs (or onto: the id of the building under the finger) they go straight in, and are thankful if it is what they
-- wanted. Otherwise they walk to the nearest way. Returns that place.
function Crowd.drop(self: Crowd, p: Person, reach: number?, onto: any): Place?
	if p.doing ~= "held" then
		return nil
	end
	local x, z = p.x1, p.z1
	stand(self, p, 0.6)
	p.doing, p.node, p.road, p.back = "fall", 0, nil, false
	local best: Place?, least = nil, (reach or 4) ^ 2
	for _, place in self.list do
		local far = if place.id == onto then -1 else (place.x - x) ^ 2 + (place.z - z) ^ 2
		if far <= least and next(place.gives) and place.point and (not place.only or p.home == place.id) then
			best, least = place, far
		end
	end
	local glad = false
	if best then
		p.goal, p.node = best, best.point :: number
		p.avoid[best.id] = nil
		for want in best.gives do
			glad = glad or (p.wants[want] or 0) >= Crowd.WANT
		end
	end
	feel(p, if glad then 15 else -2)
	Crowd.say(self, p, if glad then "thanks" else "dropped", best)
	return best
end
-- Something new stands here: everybody around stops, turns to it and jumps. Returns how many.
function Crowd.celebrate(self: Crowd, x: number, z: number, radius: number, place: Place?): number
	local count = 0
	for _, p in self.people do
		local px, pz = Crowd.where(p, self.now)
		if (px - x) ^ 2 + (pz - z) ^ 2 <= radius * radius and p.doing ~= "held" and not Crowd.hidden(p, self.now) then
			count += 1
			local long = 1.6 + draw(self) * 1.6
			p.cheer = self.now + long
			feel(p, 5)
			if math.abs(px - x) + math.abs(pz - z) > 0.1 then
				p.look = math.atan2(px - x, pz - z)
			end
			if p.doing == "walk" or p.doing == "stand" then
				local left = math.max(0, p.t1 - math.max(self.now, p.t0))
				p.x0, p.z0, p.t0, p.t1 = px, pz, self.now + long, self.now + long + left
				p.till = math.max(p.till + long, p.t1)
			end
			if count % 4 == 1 then
				Crowd.say(self, p, "new", place)
			end
		end
	end
	return count
end

-- SITTING AND REACTING -----------------------------------------------------------------------------------------------------------------
-- Sits at x, z, `high` studs above the ground (a bench, a roof: see Seats.luau), facing `yaw`. After `seconds` they get up and walk on.
function Crowd.sit(self: Crowd, p: Person, x: number, z: number, high: number, seconds: number, yaw: number?)
	leave(self, p)
	stand(self, p, seconds)
	p.x0, p.z0, p.x1, p.z1 = x, z, x, z
	p.doing, p.goal, p.node, p.road, p.back, p.high = "sit", nil, 0, nil, false, high
	p.yaw = yaw or p.yaw
end
-- Something happens at x, z. how: "look" (stop and turn to it), "come" (walk up to it, a few studs short), "flee" (hurry away from it).
-- Those who are held, sitting or indoors take no notice. They cross the ground in a straight line, then find the ways again. Returns how many.
function Crowd.react(self: Crowd, x: number, z: number, radius: number, how: string, about: string?): number
	local count = 0
	for _, p in self.people do
		local px, pz = Crowd.where(p, self.now)
		local far = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
		if far <= radius and (p.doing == "walk" or p.doing == "stand") then
			count += 1
			local ux, uz = 0, 1
			if far > 0.1 then
				ux, uz = (px - x) / far, (pz - z) / far
			end
			if how == "look" then
				stand(self, p, 1.5 + draw(self) * 1.5)
				p.x0, p.z0, p.x1, p.z1 = px, pz, px, pz
			else
				local ring = if how == "flee" then far + 8 + draw(self) * 6 else math.min(far, 3 + draw(self) * 2)
				p.run = if how == "flee" then 2 else 1.4
				walk(self, p, x + ux * ring, z + uz * ring)
				p.till = p.t1 + (if how == "come" then 2 + draw(self) * 2 else 0)
			end
			p.node, p.road, p.back, p.goal = 0, nil, false, nil
			p.yaw = math.atan2(-ux, -uz)
			p.look = p.yaw
			if about and count % 3 == 1 then
				Crowd.say(self, p, about)
			end
		end
	end
	return count
end

-- WHAT THE PLAYER SHOULD KNOW ----------------------------------------------------------------------------------------------------------
-- What was said in the last minute, the most frequent first: { about = "no:food", count = 12, line = "..." }. The first "no:..." is what to build next.
function Crowd.report(self: Crowd, seconds: number?): { { about: string, count: number, line: string } }
	type Row = { about: string, count: number, line: string }
	local by, out = {} :: { [string]: Row }, {} :: { Row }
	for _, p in self.people do
		if p.about ~= "" and self.now - p.since <= (seconds or 60) then
			local row = by[p.about] or { about = p.about, count = 0, line = p.thought }
			if row.count == 0 then
				by[p.about] = row
				table.insert(out, row)
			end
			row.count += 1
		end
	end
	table.sort(out, function(a, b)
		return if a.count ~= b.count then a.count > b.count else a.about < b.about
	end)
	return out
end
function Crowd.mood(self: Crowd): number -- the middle of all, 0 to 100
	local sum = 0
	for _, p in self.people do
		sum += p.mood
	end
	return if #self.people > 0 then sum / #self.people else 50
end

function Crowd.new(o: Options): Crowd
	local lines, order = table.clone(People.LINES), {}
	for about, list in (o.lines or {}) :: { [string]: { string } } do
		lines[about] = list
	end
	local wants: { [string]: number } = o.wants or { food = 80, fun = 50, rest = 120 }
	for want, seconds in wants do
		if seconds <= 0 then
			error(`{want}: the seconds must be more than 0`, 2)
		end
		table.insert(order, want)
	end
	table.sort(order)
	return setmetatable({
		now = 0, people = {}, places = {}, list = {}, wants = wants, order = order, lines = lines, thinks = 0,
		ways = o.ways, router = Ways.router(o.ways, o.kinds or { path = 1, pavement = 1, crossing = 1.5 }), version = o.ways.version,
		speed = o.speed or 4, wide = o.wide or 1.6, gap = o.gap or 1.5, far = o.far or 60, reach = o.reach or 20, exit = o.exit, money = o.money or 30,
		gate = o.gate, tell = o.tell or function() end,
		owed = 0, cursor = 0, last = 0, limit = Crowd.MAPS, state = 1 + (o.seed or 1) * 7919 % (2 ^ 31 - 2),
	}, Crowd) :: any
end

return Crowd
