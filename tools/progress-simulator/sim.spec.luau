-- lune run sim.spec     (from this folder)
local T = require("../../code/tests/harness")
local Sim = require("./sim")
local pebbles = require("./pebbles")
local process = require("@lune/process")

local function off(rows): { string }
	local list = {}
	for _, r in rows do
		if r.off then
			table.insert(list, r.name)
		end
	end
	return list
end

T.it("the example's prices give its minutes", function()
	T.eq(#off(Sim.check(pebbles, 300)), 0)
end)
T.it("one price 20 times as high is found", function()
	local broken = table.clone(pebbles)
	broken.goals = table.clone(pebbles.goals)
	broken.goals[3] = table.clone(broken.goals[3])
	broken.goals[3].price *= 20
	T.ok(table.find(off(Sim.check(broken, 300)), "Mine cart"), "not found")
end)
T.it("solving gives the aimed minutes, also to players it has not seen", function()
	local game = table.clone(pebbles)
	game.goals = { { name = "A", minute = 4, mult = 2 }, { name = "B", minute = 20 } }
	game.goals = Sim.solve(game, 300, 5)
	T.eq(#off(Sim.check(game, 300, 9)), 0)
	T.ok(game.goals[2].price > game.goals[1].price)
end)
T.it("the same numbers every time", function()
	T.eq(Sim.check(pebbles, 50, 3)[5].median, Sim.check(pebbles, 50, 3)[5].median)
end)
T.it("a goal without a price is refused", function()
	local game = table.clone(pebbles)
	game.goals = { { name = "A", minute = 1 } }
	T.breaks(function()
		Sim.check(game, 5)
	end)
end)

process.exit(if T.finish() > 0 then 1 else 0)
