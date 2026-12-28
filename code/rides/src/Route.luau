--!strict
-- Route.luau: something that drives round and round with stops. Where it is, is a sum of the time alone. No Roblox.
--   * Every device that uses the same clock sees it in the same place: nothing is ever sent. On Roblox the clock is workspace:GetServerTimeNow().
--   * It pulls away and brakes softly at every stop.
--
--   local route = Route.new({ { 0, 0 }, { 60, 0 }, { 60, 40 }, { 0, 40 } }, { speed = 12, wait = 4, stops = { 1, 3 } })
--   local x, z, yaw, standing = Route.at(route, time)       standing: the number of the stop it waits at, or nil
local Route = {}

export type Options = {
	speed: number?, -- studs a second on the way (10)
	wait: number?, -- seconds at each stop (3)
	stops: { number }?, -- which points it stops at (the first)
	round: number?, -- studs: the corners are turned within this (4)
}
type Point = { number }
type Leg = { from: number, far: number, t: number, long: number, stop: number? }
export type Route = { points: { Point }, marks: { number }, length: number, legs: { Leg }, period: number, round: number }

function Route.new(points: { Point }, o: Options?): Route
	local with: Options = o or {}
	assert(#points >= 2, "a route needs two points or more")
	local speed, wait = with.speed or 10, with.wait or 3
	-- marks[i]: how far along the loop point i lies
	local marks, length = {}, 0
	for i, a in points do
		marks[i] = length
		local b = points[i % #points + 1]
		length += math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
	end
	local stops = table.clone(with.stops or { 1 })
	table.sort(stops)
	local legs: { Leg }, t = {}, 0
	for i, stop in stops do
		table.insert(legs, { from = marks[stop], far = 0, t = t, long = wait, stop = stop })
		t += wait
		local far = (marks[stops[i % #stops + 1]] - marks[stop]) % length
		if far <= 0 then
			far = length
		end
		-- soft start and end take longer: at its fastest it goes `speed`
		local long = far * 1.5 / speed
		table.insert(legs, { from = marks[stop], far = far, t = t, long = long, stop = nil })
		t += long
	end
	return { points = points, marks = marks, length = length, legs = legs, period = t, round = with.round or 4 }
end

-- The point so many studs along the loop, corners not yet rounded.
local function along(route: Route, far: number): (number, number)
	far %= route.length
	local i = #route.points
	while route.marks[i] > far do
		i -= 1
	end
	local a, b = route.points[i], route.points[i % #route.points + 1]
	local long = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
	local k = if long > 0 then (far - route.marks[i]) / long else 0
	return a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k
end

-- How far along, at this time. Second: the stop it waits at.
function Route.far(route: Route, time: number): (number, number?)
	local t = time % route.period
	for _, leg in route.legs do
		if t < leg.t + leg.long then
			local k = (t - leg.t) / leg.long
			return leg.from + leg.far * k * k * (3 - 2 * k), leg.stop
		end
	end
	return 0, nil
end

-- yaw: radians, for CFrame.Angles(0, yaw, 0) on a thing whose front is -Z.
function Route.at(route: Route, time: number): (number, number, number, number?)
	local far, stop = Route.far(route, time)
	-- two points a little behind and ahead: their middle cuts the corner, their line is the heading
	local ax, az = along(route, far - route.round)
	local bx, bz = along(route, far + route.round)
	local x, z = along(route, far)
	return (ax + bx + 2 * x) / 4, (az + bz + 2 * z) / 4, math.atan2(ax - bx, az - bz), stop
end

-- Getting on or off: a hop from one point to another. share: 0 to 1.
function Route.hop(share: number, ax: number, ay: number, az: number, bx: number, by: number, bz: number, high: number?): (number, number, number)
	local k = math.clamp(share, 0, 1)
	return ax + (bx - ax) * k, ay + (by - ay) * k + 4 * k * (1 - k) * (high or 3), az + (bz - az) * k
end

return Route
