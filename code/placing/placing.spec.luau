local T = require("../tests/harness")
local Grid = require("./src/Grid")
local Hold = require("./src/Hold")
local Undo = require("./src/Undo")
local it, ok, eq, near = T.it, T.ok, T.eq, T.near

local function states(cells: { any }): { [string]: number }
	local n = {}
	for _, cell in cells do
		n[cell.state] = (n[cell.state] or 0) + 1
	end
	return n
end

it("cells are green, red or pale, and only a piece that is all green fits", function()
	local g = Grid.new(2, 10, 10)
	local cells, fits = Grid.under(g, 0, 0, 0, 4, 4)
	eq(#cells, 4)
	ok(fits)
	ok(Grid.put(g, "a", 0, 0, 0, 4, 4))
	local over, no = Grid.under(g, 2, 0, 0, 4, 4)
	eq(states(over).taken, 2)
	eq(no, false)
	eq(Grid.put(g, "b", 2, 0, 0, 4, 4), false)
	ok(Grid.put(g, "b", 4, 0, 0, 4, 4), "beside it")
	eq(states((Grid.under(g, 10, 0, 0, 4, 4))).out, 2)
	ok(Grid.put(g, "a", 0, 2, 0, 4, 4), "its own cells are no hindrance")
	Grid.take(g, "b")
	ok(select(2, Grid.under(g, 4, 0, 0, 4, 4)))
end)
it("a turned piece covers other cells", function()
	local g = Grid.new(2, 20, 20)
	local flat = Grid.under(g, 0, 0, 0, 8, 2)
	local upright = Grid.under(g, 0, 0, math.pi / 2, 8, 2)
	for _, cell in flat do
		ok(math.abs(cell.z) <= 1)
	end
	for _, cell in upright do
		ok(math.abs(cell.x) <= 1)
	end
end)
it("it does not jump when taken, nor flicker between two cells", function()
	local h = Hold.new(10, 4, 0, 11.3, 3)
	Hold.drag(h, 11.3, 3, 2)
	eq(h.x, 10)
	eq(h.z, 4)
	Hold.drag(h, 12.5, 3, 2) -- a little past the half
	eq(h.x, 10)
	Hold.drag(h, 12.9, 3, 2)
	eq(h.x, 12)
	Hold.drag(h, 12.1, 3, 2) -- back a little: it stays
	eq(h.x, 12)
end)
it("one tap turns, the next stops it on a step", function()
	local h = Hold.new(0, 0, 0, 0, 0)
	Hold.tap(h)
	for _ = 1, 40 do
		Hold.step(h, 1 / 40)
	end
	near(h.turn, math.rad(55), 1e-6)
	Hold.tap(h)
	for _ = 1, 60 do
		Hold.step(h, 1 / 60)
	end
	near(h.turn, math.rad(60), 1e-6)
end)
it("beside a street it stands flush and looks at it, from both sides", function()
	local streets = { { -20, 0, 20, 0, 4 } }
	for _, side in { 1, -1 } do
		local x, z, turn = Hold.along(3, side * 8.5, 6, streets, 3)
		eq(x, 3)
		near(z :: number, side * 7, 1e-6)
		-- -Z turned by turn: (-sin, -cos), towards the street
		near(-math.cos(turn :: number), -side, 1e-6)
		near(-math.sin(turn :: number), 0, 1e-6)
	end
	eq((Hold.along(3, 20, 6, streets, 3)), nil)
end)
it("undo takes the last step first, and not without end", function()
	local u, done = Undo.new(), {}
	for i = 1, Undo.MOST + 5 do
		Undo.note(u, function()
			table.insert(done, i)
		end)
	end
	while Undo.back(u) do
	end
	eq(#done, Undo.MOST)
	eq(done[1], Undo.MOST + 5)
end)

return T.finish
