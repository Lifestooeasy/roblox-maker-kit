-- lune run crowds/example     a tiny park, told in words: what they do, and what the player should build next
local Crowd = require("./src/Crowd")
local Ways = require("./src/Ways")

-- Any shape will do: a street with a bend, a path that leaves it and comes back, a crossing to the other side.
local ways = Ways.new()
ways:path({ { 0, 0 }, { 40, 0 }, { 70, 20 }, { 70, 60 } }, { kind = "pavement" })
ways:path({ { 30, 0 }, { 25, 30 }, { 45, 50 }, { 70, 50 } }, { kind = "path" })
ways:path({ { 40, 0 }, { 40, -12 } }, { kind = "crossing" })
ways:path({ { 0, -12 }, { 80, -12 } }, { kind = "pavement" })
local gate = ways:dock(0, 0) :: number

local crowd = Crowd.new({ seed = 4, ways = ways, wants = { food = 45, fun = 40, rest = 90 }, exit = gate })
crowd:place({ id = "snacks", name = "Snack Bar", x = 20, z = 4, gives = { food = 1 }, price = 3, secs = 3, seats = 2, says = { "I love this donut!" } })
crowd:place({ id = "bins", name = "Old Bins", x = 60, z = -14, gives = {}, smells = 8 })
-- a house of 14 by 10, turned by 30 degrees: its door is in the middle of the front
local x, z = Ways.door(48, 34, math.rad(30), 10)
crowd:place({ id = "slide", name = "Big Slide", x = x, z = z, turn = math.rad(30), gives = { fun = 1 }, price = 5, secs = 6, seats = 6, inside = true })
for _ = 1, 40 do
	crowd:join()
end

local function look(title: string)
	print(`\n{title}: {#crowd.people} people, mood {math.round(crowd:mood())} of 100, {crowd:inside("slide")} in the Big Slide`)
	for i, row in crowd:report(60) do
		if i <= 5 then
			print(`  {row.count} x {row.about}  "{row.line}"`)
		end
	end
end
local function minutes(n: number)
	for _ = 1, n * 60 * 60 do
		crowd:step(1 / 60)
	end
end
minutes(2)
look("After two minutes")
print("\nThere is no bench, and they say so. Two benches, please.")
for i, at in { { 10, 2 }, { 28, 26 } } do
	local bench = crowd:place({ id = "bench" .. i, name = "Bench", x = at[1], z = at[2], turn = math.pi, gives = { rest = 1 }, secs = 8, seats = 3 })
	print(`  {crowd:celebrate(bench.x, bench.z, 25, bench)} people cheer`)
end
minutes(2)
look("Two minutes later")

local p = crowd.people[1]
print(`\nTapped: {p.name}, {Crowd.face(p)}, {p.money} coins, {p.doing}. "{p.thought}"`)
crowd:lift(p)
print(`Lifted: "{p.thought}"`)
crowd:carry(p, 20, 3)
local place = crowd:drop(p)
print(`Dropped at the {if place then place.name else "roadside"}: "{p.thought}"`)
