local T = require("../tests/harness")
local Grid = require("./src/Grid")
local Hold = require("./src/Hold")
local Undo = require("./src/Undo")
local Walls = require("./src/Walls")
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

-- one house of 8 x 6 at 0, 0; its front is -Z
local ONE = { { x = 0, z = 0, turn = 0, wide = 8, deep = 6 } }
it("near a wall it clicks to it, fronts in line, and turns flat; far away it does not", function()
	local s = Walls.click(ONE, 9, -1.5, 0.2, 6, 4) :: any
	near(s.x, 7, 1e-6) -- wall to wall: 4 + 3
	near(s.z, -1, 1e-6) -- both fronts at -3
	near(s.turn, 0, 1e-6)
	eq(Walls.click(ONE, 14, 0, 0, 6, 4), nil)
	local lines = Walls.shared(ONE, s.x, s.z, s.turn, 6, 4)
	eq(#lines, 1)
	near(lines[1].x, 4, 1e-6)
	near(lines[1].long, 4, 1e-6)
	eq(#Walls.shared(ONE, 7.5, -1, 0, 6, 4), 0) -- half a stud off is not wall to wall
	-- a quarter turned: its long side lies along the wall
	near((Walls.click(ONE, 7, -1, math.pi / 2, 6, 4) :: any).x, 6, 1e-6)
end)
it("it never clicks into another house, and finds the corner between two", function()
	local two = { ONE[1], { x = 9, z = 8, turn = 0, wide = 10, deep = 6 } } -- the second one stands behind on the right
	local s = Walls.click(two, 8, 2.4, 0, 6, 4) :: any
	near(s.x, 7, 1e-6)
	near(s.z, 3, 1e-6) -- its back at 5, where the second one begins
	eq(#Walls.shared(two, s.x, s.z, s.turn, 6, 4), 2)
	local state = 7
	local function draw(from: number, to: number): number
		state = state * 48271 % 2147483647
		return from + (to - from) * state / 2147483647
	end
	local clicked = 0
	for _ = 1, 3000 do -- anywhere, any way round, beside three houses of which one stands askew
		local town = { ONE[1], two[2], { x = -9, z = 6, turn = 0.6, wide = 7, deep = 5 } }
		local wide, deep = draw(3, 10), draw(3, 10)
		local at = Walls.click(town, draw(-20, 20), draw(-20, 20), draw(0, 7), wide, deep)
		if at then
			clicked += 1
			ok(#Walls.shared(town, at.x, at.z, at.turn, wide, deep) > 0, "it touches a wall")
			for _, b in town do
				eq(Walls.hits({ x = at.x, z = at.z, turn = at.turn, wide = wide, deep = deep }, b), false)
			end
		end
	end
	ok(clicked > 500, `only {clicked}`)
end)
it("your own rules hold: what they forbid is not offered", function()
	local s = Walls.click(ONE, 7, 0, 0, 6, 4, nil, function(_, z)
		return z >= 0
	end) :: any
	ok(s.z >= 0)
end)
it("a shaky hand does not make it tremble", function()
	-- the hand rests at one spot and shakes by up to 0.5 studs, 60 times a second, for 5 seconds: how often does the house move?
	local function moves(x: number, z: number, remember: boolean): number
		local state, last, had, n = 11, nil :: any, nil :: any, 0
		local function shake(): number
			state = state * 48271 % 2147483647
			return state / 2147483647 - 0.5
		end
		for i = 1, 300 do
			local s = Walls.click(ONE, x + shake(), z + shake(), 0, 6, 4, if remember then last else nil)
			if i > 1 and (s == nil) ~= (had == nil) or (s and had and (math.abs(s.x - had.x) > 1e-6 or math.abs(s.z - had.z) > 1e-6)) then
				n += 1
			end
			last, had = s, s
		end
		return n
	end
	-- on the edge of the reach; between front in line and back in line; around the corner of the house
	for _, spot in { { 11, -1 }, { 8, 0.25 }, { 4, -3 }, { 10.8, 1 } } do
		local with, without = moves(spot[1], spot[2], true), moves(spot[1], spot[2], false)
		ok(with <= 2, `at {spot[1]}, {spot[2]} it moves {with} times`)
		ok(without >= 10, `the test is no good at {spot[1]}, {spot[2]}: without the memory it moves only {without} times`)
	end
end)
it("a hand that goes on pulls it off the wall, and along it", function()
	local last = nil :: any
	local seen = {}
	for x = 7, 14, 0.1 do
		last = Walls.click(ONE, x, -1, 0, 6, 4, last)
		table.insert(seen, last ~= nil)
	end
	ok(seen[1])
	eq(seen[#seen], false)
	local long, at, stops = { { x = 0, z = 0, turn = 0, wide = 8, deep = 40 } }, nil :: any, {}
	for z = -10, 10, 0.1 do
		at = Walls.click(long, 7, z, 0, 6, 4, at)
		ok(at and math.abs(at.z - z) <= Walls.STEP + Walls.STAY, "it stays behind the hand")
		stops[at.z] = true
	end
	local n = 0
	for _ in stops do
		n += 1
	end
	ok(n >= 8 and n <= 21, `{n} stops`)
end)

return T.finish
