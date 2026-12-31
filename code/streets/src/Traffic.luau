--!strict
-- Traffic.luau: cars on a Net. They keep to the right, keep their distance, give way at crossings and wait for whoever is in front. No Roblox.
--   * Give way: before a node with three arms or more a car asks for it; only one has it at a time, the first to ask. The others stop short.
--   * A round bend is a curve from one lane to the next, so nothing snaps round.
--   local traffic = Traffic.new(net, { cars = 8, seed = 1, blocked = function(x, z) -> boolean })
--   Traffic.step(traffic, dt)          Traffic.at(traffic, car) -> x, z, yaw (for a front that is -Z)
local Net = require("./Net")

local Traffic = {}
Traffic.SPEED, Traffic.PULL, Traffic.BRAKE = 14, 10, 30 -- studs a second; and a second more of it each second
Traffic.GAP = 9 -- studs from one car's middle to the next one's

export type Car = { seg: number, way: number, far: number, speed: number, next: number, held: number?, from: number?, fromWay: number? }
export type Traffic = { net: Net.Net, cars: { Car }, owner: { [number]: Car }, state: number, blocked: ((number, number) -> boolean)? }

local function draw(t: Traffic, n: number): number
	t.state = t.state * 48271 % 2147483647
	return t.state % n + 1
end

-- The node a car drives towards, and from which it comes.
local function ends(t: Traffic, seg: number, way: number): (number, number)
	local s = t.net.segments[seg]
	if way == 1 then
		return s.b, s.a
	end
	return s.a, s.b
end

-- Where to after this: any other arm; back only at a dead end.
local function choose(t: Traffic, seg: number, way: number): number
	local to = ends(t, seg, way)
	local open = {}
	for _, i in t.net.nodes[to].links do
		if i ~= seg then
			table.insert(open, i)
		end
	end
	return if #open > 0 then open[draw(t, #open)] else seg
end

local function cut(t: Traffic, node: number): number
	return t.net.nodes[node].cut -- studs before and after a node that the curve takes
end

function Traffic.new(net: Net.Net, o: { cars: number?, seed: number?, blocked: ((number, number) -> boolean)? }?): Traffic
	local t: Traffic = { net = net, cars = {}, owner = {}, state = if o and o.seed then o.seed else 1, blocked = o and o.blocked }
	local want = if o and o.cars then o.cars else 6
	-- spread them out: one place every GAP * 2 studs, as many as there is room for
	local room = {}
	for i, s in net.segments do
		for far = cut(t, s.a) + 1, s.long - cut(t, s.b) - 1, Traffic.GAP * 2 do
			table.insert(room, { i, far })
		end
	end
	while #t.cars < want and #room > 0 do
		local spot = table.remove(room, draw(t, #room)) :: any
		local car = { seg = spot[1], way = 1, far = spot[2], speed = 0, next = 0, held = nil, from = nil, fromWay = nil }
		car.next = choose(t, car.seg, car.way)
		table.insert(t.cars, car)
	end
	return t
end

-- A point of a car's lane: `far` along the segment in its direction.
local function lane(t: Traffic, seg: number, way: number, far: number): (number, number, number, number)
	local s = t.net.segments[seg]
	local _, from = ends(t, seg, way)
	local n = t.net.nodes[from]
	local ux, uz = s.ux * way, s.uz * way
	local side = t.net.wide / 4 -- right of the middle line
	return n.x + ux * far - uz * side, n.z + uz * far + ux * side, ux, uz
end

local function wayFrom(t: Traffic, seg: number, node: number): number
	return if t.net.segments[seg].a == node then 1 else -1
end

-- In a node: a curve from the end of one lane to the start of the next. k: 0 to 1.
local function curve(t: Traffic, seg: number, way: number, next: number, k: number): (number, number, number)
	local to = ends(t, seg, way)
	local c = cut(t, to)
	local ax, az, ux, uz = lane(t, seg, way, t.net.segments[seg].long - c)
	local bx, bz, vx, vz = lane(t, next, wayFrom(t, next, to), c)
	-- the bend point: where the two lanes would meet; straight on or back, the middle
	local d = ux * vz - uz * vx
	local mx, mz = (ax + bx) / 2, (az + bz) / 2
	if math.abs(d) > 0.2 then
		local along = ((bx - ax) * vz - (bz - az) * vx) / d
		mx, mz = ax + ux * along, az + uz * along
	elseif ux * vx + uz * vz < 0 then -- turning back: out into the node
		mx, mz = mx + ux * c, mz + uz * c
	end
	local u = 1 - k
	local x, z = u * u * ax + 2 * u * k * mx + k * k * bx, u * u * az + 2 * u * k * mz + k * k * bz
	local hx, hz = u * (mx - ax) + k * (bx - mx), u * (mz - az) + k * (bz - mz)
	return x, z, math.atan2(-hx, -hz)
end

function Traffic.at(t: Traffic, car: Car): (number, number, number)
	local to, from = ends(t, car.seg, car.way)
	local left, c = t.net.segments[car.seg].long - car.far, cut(t, to)
	if left < c then
		return curve(t, car.seg, car.way, car.next, (c - left) / (2 * c))
	end
	c = cut(t, from)
	if car.far < c and car.from then
		return curve(t, car.from, car.fromWay :: number, car.seg, 0.5 + car.far / (2 * c))
	end
	local x, z, ux, uz = lane(t, car.seg, car.way, car.far)
	return x, z, math.atan2(-ux, -uz)
end

local function busy(t: Traffic, node: number): boolean
	return #t.net.nodes[node].links >= 3
end

-- Is there room behind the node on the way out? Without this, queues bite each other's tails and the whole town stands.
local function room(t: Traffic, car: Car): boolean
	local to = ends(t, car.seg, car.way)
	local way = wayFrom(t, car.next, to)
	for _, other in t.cars do
		if other ~= car and other.seg == car.next and other.way == way and other.far < cut(t, to) + Traffic.GAP + 3 then
			return false
		end
	end
	return true
end

-- May this car go on by `ahead` studs? Not if somebody is just in front of it.
local function clear(t: Traffic, car: Car): boolean
	local x, z, yaw = Traffic.at(t, car)
	local fx, fz = -math.sin(yaw), -math.cos(yaw)
	for _, other in t.cars do
		-- whoever waits at the line of a node that is mine right now is not in my way, however close my curve passes
		local waits = car.held ~= nil and other.seg ~= car.seg and (ends(t, other.seg, other.way)) == car.held and t.net.segments[other.seg].long - other.far >= cut(t, car.held :: number)
		if other ~= car and not waits then
			local ox, oz = Traffic.at(t, other)
			local ahead = (ox - x) * fx + (oz - z) * fz
			local beside = math.abs((ox - x) * fz - (oz - z) * fx)
			if ahead > 0 and ahead < Traffic.GAP and beside < t.net.wide / 5 then
				return false
			end
		end
	end
	return not (t.blocked and t.blocked(x + fx * Traffic.GAP * 0.7, z + fz * Traffic.GAP * 0.7))
end

function Traffic.step(t: Traffic, dt: number)
	dt = math.min(dt, 0.1)
	for _, car in t.cars do
		local s = t.net.segments[car.seg]
		local to, from = ends(t, car.seg, car.way)
		local c = cut(t, to)
		local left = s.long - car.far
		local stop = math.huge -- studs until it must stand
		if busy(t, to) and t.owner[to] ~= car then
			-- ask a little before the line; free: it is mine until I am through
			if left < c + 6 and not t.owner[to] and clear(t, car) and room(t, car) then
				t.owner[to], car.held = car, to
			else
				stop = math.max(0, left - c - 0.5)
			end
		end
		local goal = if clear(t, car) then math.min(Traffic.SPEED, math.sqrt(2 * Traffic.BRAKE * 0.6 * stop)) else 0
		car.speed += math.clamp(goal - car.speed, -Traffic.BRAKE * dt, Traffic.PULL * dt)
		car.far += math.min(car.speed * dt, stop)
		-- out of a node that it held: give it back
		if car.held and car.held ~= to and car.far > cut(t, from) then
			t.owner[car.held], car.held = nil, nil
		end
		if car.far >= s.long then
			local over = car.far - s.long
			car.from, car.fromWay = car.seg, car.way
			car.way = wayFrom(t, car.next, to)
			car.seg, car.far = car.next, over
			car.next = choose(t, car.seg, car.way)
		end
	end
end

return Traffic
