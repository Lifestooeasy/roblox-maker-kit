local T = require("../tests/harness")
local rbx = require("@lune/roblox")
local Crowd = require("./src/Crowd")
local Ways = require("./src/Ways")
local Seats = require("./src/Seats")
local Thoughts = require("./src/Thoughts")
local it, ok, eq, near = T.it, T.ok, T.eq, T.near
local V = rbx.Vector3.new

local function quad(x0: number, x1: number, y: number, z0: number, z1: number, into: { any }): { any }
	table.insert(into, { a = V(x0, y, z0), b = V(x1, y, z0), c = V(x1, y, z1) })
	table.insert(into, { a = V(x0, y, z0), b = V(x1, y, z1), c = V(x0, y, z1) })
	return into
end
local function town(): any
	local crowd = Crowd.new({ seed = 4, ways = Ways.grid(5, 1, 10), wants = { food = 500 }, wide = 0 })
	for _ = 1, 12 do
		crowd:join()
	end
	return crowd
end
local function run(crowd: any, seconds: number)
	for _ = 1, seconds * 30 do
		crowd:step(1 / 30)
	end
end

it("a bench gets seats at its height, apart from each other", function()
	local seats = Seats.find(quad(-3, 3, 1.2, -1, 1, {}), { most = 3, apart = 1.5 })
	eq(#seats, 3)
	for i, a in seats do
		near(a.y, 1.2, 1e-6)
		for j = i + 1, #seats do
			ok((a.x - seats[j].x) ^ 2 + (a.z - seats[j].z) ^ 2 >= 1.5 ^ 2 - 1e-6, "too close")
		end
	end
end)
it("under a roof nobody sits, on a slope nobody sits, on a pole there is no room", function()
	local covered = quad(-3, 3, 4, -2, 2, quad(-3, 3, 1, -2, 2, {}))
	eq(#Seats.find(covered, { highest = 2 }), 0)
	eq(Seats.find(covered, { most = 1 })[1].y, 4)
	eq(#Seats.find({ { a = V(0, 0, 0), b = V(4, 3, 0), c = V(0, 0, 4) } }), 0)
	eq(#Seats.find(quad(0, 0.4, 2, 0, 0.4, {})), 0)
end)
it("the front is taken first, and a turned shape turns its seats", function()
	local top = quad(-2, 2, 1, -3, 3, {})
	ok(Seats.find(top, { most = 1 })[1].z < -2)
	ok(Seats.find(top, { most = 1, front = 1 })[1].z > 2)
	local x, y, z = Seats.at({ x = 1, y = 2, z = 0 }, 10, 20, math.pi / 2)
	near(x, 10, 1e-6)
	eq(y, 2)
	near(z, 19, 1e-6)
end)
it("whoever sits stays put, takes no notice, and walks on afterwards", function()
	local crowd = town()
	local p = crowd.people[1]
	crowd:sit(p, 13, 4, 1.2, 5)
	run(crowd, 3)
	eq(p.doing, "sit")
	local x, z = Crowd.where(p, crowd.now)
	near(x, 13, 1e-6)
	near(z, 4, 1e-6)
	crowd:react(13, 4, 5, "flee")
	eq(p.doing, "sit")
	run(crowd, 6)
	ok(p.doing ~= "sit", "still sitting")
	eq(p.high, nil)
end)
it("they come to look, or flee, and find the ways again", function()
	for _, how in { "come", "flee" } do
		local crowd = town()
		run(crowd, 2)
		local before = {}
		for _, p in crowd.people do
			local x, z = Crowd.where(p, crowd.now)
			before[p] = math.sqrt((x - 20) ^ 2 + z ^ 2)
		end
		ok(crowd:react(20, 0, 100, how) > 0)
		run(crowd, 1)
		local closer, farther = 0, 0
		for _, p in crowd.people do
			local x, z = Crowd.where(p, crowd.now)
			local now = math.sqrt((x - 20) ^ 2 + z ^ 2)
			closer += if now < before[p] - 0.5 then 1 else 0
			farther += if now > before[p] + 0.5 then 1 else 0
		end
		ok(if how == "come" then closer > farther else farther > closer, `{how}: {closer} closer, {farther} farther`)
		run(crowd, 40)
		for _, p in crowd.people do
			local _, z = Crowd.where(p, crowd.now)
			ok(math.abs(z) < 0.1, "back on the street")
		end
	end
end)
it("bubbles go to the nearest of those who just said something", function()
	local crowd = town()
	run(crowd, 2)
	for i, p in crowd.people do
		p.thought, p.about, p.since = if i <= 6 then "Hello!" else "", "new", crowd.now
	end
	local chosen = Thoughts.choose(crowd, 0, 0, 3, {})
	eq(#chosen, 3)
	local function far(p: any): number
		local x, z = Crowd.where(p, crowd.now)
		return x * x + z * z
	end
	ok(far(chosen[1]) <= far(chosen[2]) and far(chosen[2]) <= far(chosen[3]))
	eq(#Thoughts.choose(crowd, 5000, 0, 3, {}), 0)
	ok(Thoughts.choose(crowd, 0, 0, 3, { [chosen[1]] = true })[1] ~= chosen[1])
	run(crowd, 0)
	crowd.now += 5
	eq(#Thoughts.choose(crowd, 0, 0, 3, {}), 0)
end)

return T.finish
