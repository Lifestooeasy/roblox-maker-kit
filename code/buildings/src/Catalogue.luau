--!strict
-- Catalogue.luau: twelve buildings and things, drawn with the pen of ../shapes (Poly): houses, shops, nature and one large landmark. Each in three sizes of detail.
--   local p = Poly.new(7)
--   Catalogue.draw(p, "bakery", 3)        3: near (windows, door, small things), 2: middle (body, roof, door), 1: far (the outline, a handful of facets)
--   local house = p:build("bakery")
-- Everything stands on height 0 around 0, 0, 0, and its front is -Z. One name, one outline at every size: that is why swapping is not noticed.
local Catalogue = {}

local V, C = Vector3.new, CFrame.new
local function hex(s: string): Color3
	return Color3.fromHex(s)
end
local WALL, CREAM, RED, BLUE, GREEN = hex("E8B48C"), hex("F5E6C4"), hex("D9574A"), hex("4F8FD6"), hex("5CAB57")
local BROWN, GLASS, WHITE, GREY, GOLD, LEAF, DARK = hex("8A5A36"), hex("9FD8F0"), hex("F4F4F4"), hex("9AA0AA"), hex("F2C14E"), hex("7CC257"), hex("4E4A55")

-- A box that stands on height y. The pen's own box is centred.
local function block(p: any, x: number, y: number, z: number, w: number, h: number, d: number, paint: Color3)
	p:box(C(x, y + h / 2, z), V(w, h, d), paint)
end
local function roof(p: any, y: number, w: number, h: number, d: number, paint: Color3, gable: Color3)
	p:roof(C(0, y + h / 2, 0), V(w, h, d), paint, gable)
end
-- windows on the front, evenly across, `rows` above each other
local function windows(p: any, wide: number, front: number, n: number, rows: number, y: number)
	for row = 0, rows - 1 do
		for i = 1, n do
			local x = -wide / 2 + wide * (i - 0.5) / n
			block(p, x, y + row * 2.6, -front - 0.08, 1.5, 1.6, 0.16, WHITE)
			block(p, x, y + row * 2.6 + 0.15, -front - 0.14, 1.2, 1.3, 0.16, GLASS)
		end
	end
end
local function door(p: any, x: number, front: number, paint: Color3)
	block(p, x, 0, -front - 0.1, 1.6, 2.8, 0.2, paint)
end
local function awning(p: any, wide: number, front: number, y: number, a: Color3)
	for i = 0, 5 do
		p:box(C(-wide / 2 + wide * (i + 0.5) / 6, y, -front - 0.8) * CFrame.Angles(-0.35, 0, 0), V(wide / 6, 0.2, 1.8), if i % 2 == 0 then a else WHITE)
	end
end
local function trunk(p: any, x: number, z: number, h: number)
	p:turned(C(x, 0, z), { { 0, 0 }, { 0.6, 0 }, { 0.4, h } }, 6, BROWN, 0.1)
end

type Draw = (p: any, level: number) -> ()
local DRAW: { [string]: Draw } = {}

-- HOUSES
DRAW.cottage = function(p, level)
	block(p, 0, 0, 0, 8, 4, 6, CREAM)
	roof(p, 4, 9, 3, 7, RED, CREAM)
	if level >= 2 then
		door(p, 0, 3, BROWN)
		block(p, 2.4, 4.5, 1, 1, 3, 1, GREY) -- chimney
	end
	if level >= 3 then
		windows(p, 8, 3, 2, 1, 1.4)
	end
end
DRAW.townhouse = function(p, level)
	block(p, 0, 0, 0, 7, 9, 6, WALL)
	roof(p, 9, 7.6, 2.4, 6.8, BLUE, WALL)
	if level >= 2 then
		door(p, -1.8, 3, DARK)
		block(p, 0, 3.4, 0, 7.4, 0.4, 6.4, WHITE)
	end
	if level >= 3 then
		windows(p, 7, 3, 3, 2, 4.4)
		block(p, 1.4, 1, -3.1, 2.6, 1.8, 0.2, GLASS)
	end
end
DRAW.flats = function(p, level)
	block(p, 0, 0, 0, 10, 14, 7, CREAM)
	block(p, 0, 14, 0, 10.6, 0.8, 7.6, GREY)
	if level >= 2 then
		door(p, 0, 3.5, BLUE)
		block(p, 2.5, 14.8, 1, 3, 1.8, 2.5, WALL)
	end
	if level >= 3 then
		windows(p, 10, 3.5, 4, 4, 3.6)
		for floor = 1, 4 do
			block(p, 0, floor * 2.6 + 0.6, -3.7, 10, 0.25, 0.6, WHITE) -- ledges
		end
	end
end

-- SHOPS
DRAW.bakery = function(p, level)
	block(p, 0, 0, 0, 9, 5, 6, WALL)
	block(p, 0, 5, 0, 9.6, 0.8, 6.6, BROWN)
	if level >= 2 then
		p:turned(C(0, 6.8, -1) * CFrame.Angles(0, 0, math.pi / 2) * C(0, -2, 0), { { 0, 0 }, { 0.8, 0.4 }, { 1.1, 2 }, { 0.8, 3.6 }, { 0, 4 } }, 8, GOLD) -- a loaf on the roof
		door(p, 3, 3, BROWN)
	end
	if level >= 3 then
		block(p, -1.4, 1, -3.1, 4.8, 2.4, 0.2, GLASS)
		awning(p, 9, 3, 4, RED)
	end
end
DRAW.ice_cream = function(p, level)
	block(p, 0, 0, 0, 6, 4, 5, hex("F6B8CF"))
	p:turned(C(0, 4, 0), { { 0, 0 }, { 0.3, 0 }, { 1.9, 3.4 }, { 0, 3.4 } }, if level == 1 then 5 else 9, GOLD) -- the cone, point down
	p:ball(C(0, 8.4, 0), V(2, 1.7, 2), WHITE, if level == 3 then 1 else 0)
	if level >= 2 then
		block(p, 0, 1.6, -2.7, 6.4, 0.4, 0.8, WHITE) -- counter
	end
	if level >= 3 then
		block(p, 0, 2, -2.55, 4, 1.4, 0.2, GLASS)
		p:ball(C(0.3, 10.2, 0), V(0.6, 0.6, 0.6), RED, 1)
		awning(p, 6, 2.5, 3.8, BLUE)
	end
end
DRAW.book_shop = function(p, level)
	block(p, 0, 0, 0, 8, 6, 6, GREEN)
	roof(p, 6, 8.6, 2.6, 6.6, DARK, GREEN)
	if level >= 2 then
		door(p, -2.4, 3, CREAM)
		block(p, 0, 3.6, -3.15, 7, 1.1, 0.3, CREAM) -- the sign
	end
	if level >= 3 then
		block(p, 1.2, 0.8, -3.1, 4, 2.4, 0.2, GLASS)
		for i, paint in { RED, BLUE, GOLD, WHITE, RED, BLUE } do
			block(p, -0.3 + i * 0.45, 1, -3.3, 0.35, 0.9 + i % 3 * 0.2, 0.2, paint) -- books in the window
		end
		windows(p, 6, 3, 2, 1, 5)
	end
end

-- NATURE
DRAW.oak = function(p, level)
	trunk(p, 0, 0, 4)
	p:ball(C(0, 6, 0), V(3.4, 2.8, 3.4), LEAF, if level == 3 then 1 else 0)
	if level >= 2 then
		p:ball(C(2, 4.8, 0.6), V(2, 1.7, 2), GREEN, 0)
		p:ball(C(-1.8, 5.2, -0.8), V(2.2, 1.8, 2.2), GREEN, 0)
	end
	if level >= 3 then
		for _, at in { V(1, 6, -3), V(-2.4, 5, -2.2), V(2.6, 6.8, -1.6) } do
			p:ball(C(at), V(0.35, 0.35, 0.35), RED, 0)
		end
	end
end
DRAW.pine = function(p, level)
	trunk(p, 0, 0, 2)
	local sides = if level == 1 then 5 else 8
	if level == 1 then
		p:turned(C(0, 1.6, 0), { { 0, 0 }, { 3, 0 }, { 0, 8 } }, sides, GREEN)
		return
	end
	if level == 3 then
		p:ball(C(0, 8.6, 0), V(0.4, 0.4, 0.4), GOLD, 0) -- a star on top
	end
	for i, step in { { 3, 3.6 }, { 2.4, 3.2 }, { 1.7, 2.8 } } do
		p:turned(C(0, 1.6 + (i - 1) * 2, 0), { { 0, 0 }, { step[1], 0 }, { 0, step[2] } }, sides, GREEN, if level == 3 then 0.08 else 0)
	end
end
DRAW.rock = function(p, level)
	p:turned(C(), { { 0, 0 }, { 2.6, 0 }, { 2.2, 1.6 }, { 0, 2.8 } }, if level == 1 then 5 else 7, GREY, 0.25)
	if level >= 2 then
		p:turned(C(2.4, 0, -0.8), { { 0, 0 }, { 1.2, 0 }, { 0, 1.6 } }, 5, GREY, 0.3)
	end
	if level >= 3 then
		for i = 1, 7 do
			p:turned(C(-2.6 + i * 0.3, 0, -2.4 - i % 2 * 0.4), { { 0, 0 }, { 0.12, 0 }, { 0, 0.8 } }, 3, LEAF) -- grass
		end
	end
end
DRAW.flower_bed = function(p, level)
	block(p, 0, 0, 0, 6, 0.6, 3, BROWN)
	if level == 1 then
		block(p, 0, 0.6, 0, 5.4, 0.7, 2.4, LEAF)
		return
	end
	for i = 0, 9 do
		local x, z = -2.4 + (i % 5) * 1.2, if i < 5 then -0.7 else 0.7
		if level >= 3 then
			p:turned(C(x, 0.6, z), { { 0, 0 }, { 0.08, 0 }, { 0.08, 0.8 }, { 0, 0.8 } }, 3, GREEN)
		end
		p:ball(C(x, 1.5, z), V(0.45, 0.35, 0.45), ({ RED, GOLD, WHITE, BLUE })[i % 4 + 1], 0)
	end
end
DRAW.fountain = function(p, level)
	local sides = if level == 1 then 6 else 12
	p:turned(C(), { { 0, 0 }, { 5, 0 }, { 5, 1.2 }, { 0, 1.2 } }, sides, GREY)
	p:turned(C(), { { 0, 1.2 }, { 4.4, 1.2 }, { 0, 1.3 } }, sides, GLASS) -- water: a skin of its own height, so it does not flicker
	local top = if level == 1 then 4.8 else 4
	p:turned(C(), { { 0, 1.2 }, { 0.8, 1.2 }, { 0.5, top }, { 0, top } }, 6, GREY)
	if level >= 2 then
		p:turned(C(0, 4, 0), { { 0, 0 }, { 0.6, 0 }, { 2, 0.7 }, { 0, 0.7 } }, sides, GREY)
	end
	if level >= 3 then
		p:turned(C(0, 4.7, 0), { { 0, 0 }, { 0.25, 0 }, { 0.6, 1.6 }, { 0, 2.2 } }, 8, WHITE)
	end
end

-- THE LANDMARK
DRAW.clock_tower = function(p, level)
	block(p, 0, 0, 0, 12, 3, 12, GREY)
	block(p, 0, 3, 0, 7, 24, 7, WALL)
	block(p, 0, 27, 0, 9, 7, 9, CREAM)
	p:turned(C(0, 34, 0), { { 0, 0 }, { 6.4, 0 }, { 0, 12 } }, 4, BLUE)
	if level >= 2 then
		for i = 0, 3 do -- a face on each side
			local face = CFrame.Angles(0, i * math.pi / 2, 0) * C(0, 30.5, -4.6) * CFrame.Angles(math.pi / 2, 0, 0)
			p:turned(face, { { 0, 0 }, { 2.8, 0 }, { 2.8, 0.2 }, { 0, 0.2 } }, if level == 3 then 16 else 8, WHITE)
		end
		door(p, 0, 6, BROWN)
	end
	if level >= 3 then
		p:box(C(0, 31.4, -4.85), V(0.35, 2.2, 0.15), DARK) -- hands
		p:box(C(0.8, 30.5, -4.85), V(1.8, 0.35, 0.15), DARK)
		for _, y in { 9, 15, 21 } do
			block(p, 0, y, -3.6, 1.6, 3, 0.2, GLASS)
		end
		for x = -4, 4, 8 do
			for z = -4, 4, 8 do
				p:turned(C(x, 34, z), { { 0, 0 }, { 0.8, 0 }, { 0, 3 } }, 4, GOLD)
			end
		end
		p:ball(C(0, 46.4, 0), V(0.8, 0.8, 0.8), GOLD, 1)
	end
end

Catalogue.NAMES = { "cottage", "townhouse", "flats", "bakery", "ice_cream", "book_shop", "oak", "pine", "rock", "flower_bed", "fountain", "clock_tower" }

function Catalogue.draw(p: any, name: string, level: number)
	assert(DRAW[name], `there is no {name}`)
	DRAW[name](p, level)
end

return Catalogue
