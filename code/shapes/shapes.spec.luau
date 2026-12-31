local T = require("../tests/harness")
local Roblox = require("../tests/roblox")
local rbx = require("@lune/roblox")
local fs = require("@lune/fs")
local V, C = rbx.Vector3.new, rbx.CFrame.new
local WHITE = rbx.Color3.new(1, 1, 1)

local function fresh(): (any, any)
	local world = Roblox.new()
	return world, world.require(world.modules("shapes/src").Poly)
end
local function build(world: any, p: any, name: string, round: boolean?): any
	local part
	world.spawn("client", function()
		part = p:build(name, round)
	end)
	world.step(1)
	T.eq(world.errors[1], nil)
	return part
end
-- What the triangles enclose. Below what it should be as soon as one of them looks inwards or is missing.
local function volume(p: any): number
	local sum = 0
	for _, t in p.triangles do
		sum += t.a:Dot(t.b:Cross(t.c)) / 6
	end
	return sum
end

T.it("every shape is closed, and every facet looks outwards: also when it is moved, turned and crumpled", function()
	local _, Poly = fresh()
	local tilted = C(3, -2, 5) * rbx.CFrame.Angles(0.4, 1.1, -0.7)
	for _, at in { C(), tilted } do
		for name, one in {
			box = { 24, function(p) p:box(at, V(2, 3, 4), WHITE) end },
			roof = { 12, function(p) p:roof(at, V(4, 2, 3), WHITE) end },
			ball = { 4 / 3 * math.pi * 6, function(p) p:ball(at, V(1, 2, 3), WHITE, 3) end },
			cylinder = { math.pi * 4 * 5, function(p) p:turned(at, { { 0, 0 }, { 2, 0 }, { 2, 5 }, { 0, 5 } }, 64, WHITE) end },
			cone = { math.pi * 4 * 2, function(p) p:turned(at, { { 0, 0 }, { 2, 0 }, { 0, 6 } }, 64, WHITE) end },
		} :: { [string]: any } do
			local p = Poly.new()
			one[2](p)
			local got = volume(p)
			T.ok(math.abs(got - one[1]) < one[1] * 0.02, `{name}: encloses {got}, not {one[1]}`)
		end
	end
	local rock = Poly.new(5)
	rock:turned(tilted, { { 0, 0 }, { 2, 0 }, { 2.4, 1 }, { 1.2, 2.5 }, { 0, 3 } }, 7, WHITE, 0.15)
	T.ok(volume(rock) > 10)
end)
T.it("this check notices one facet that looks the wrong way", function()
	local _, Poly = fresh()
	local p = Poly.new()
	p:box(C(), V(2, 3, 4), WHITE)
	p.triangles[1].b, p.triangles[1].c = p.triangles[1].c, p.triangles[1].b
	T.ok(math.abs(volume(p) - 24) > 24 * 0.02)
end)
T.it("so many triangles as the file says", function()
	local world, Poly = fresh()
	for wanted, draw in {
		[12] = function(p) p:box(C(), V(1, 1, 1), WHITE) end,
		[8] = function(p) p:roof(C(), V(1, 1, 1), WHITE) end,
		[20] = function(p) p:ball(C(), V(1, 1, 1), WHITE, 0) end,
		[80] = function(p) p:ball(C(), V(1, 1, 1), WHITE) end,
		[320] = function(p) p:ball(C(), V(1, 1, 1), WHITE, 2) end,
	} :: { [number]: any } do
		local p = Poly.new()
		draw(p)
		T.eq(world.triangles[build(world, p, "x")], wanted)
	end
end)
T.it("the part stands where the shape was drawn, with a mesh and with a stand-in", function()
	for _, meshes in { true, false } do
		local world, Poly = fresh()
		world.meshes = meshes
		local p = Poly.new()
		p:box(C(10, 3, 0), V(2, 6, 4), WHITE)
		local part = build(world, p, "Box", true)
		T.eq(part.ClassName, if meshes then "MeshPart" else "Part")
		T.eq(part:GetAttribute("StandIn") == nil, meshes)
		T.eq(part.CFrame.Position, V(10, 3, 0))
		T.eq(part.Size, V(2, 6, 4))
	end
end)
T.it("many at once: made in turn, all of them there, no mesh left open", function()
	local world, Poly = fresh()
	local parts = {}
	for i = 1, 30 do
		world.spawn("client", function()
			local p = Poly.new(i)
			p:ball(C(), V(1, 1, 1), WHITE)
			table.insert(parts, p:build("Ball"))
		end)
	end
	world.step(5)
	T.eq(#parts, 30)
	T.eq(world.mostMeshes, 1)
	T.eq(world.openMeshes, 0)
end)
T.it("the example: a house and three trees, on the ground, and what they cost", function()
	local world = Roblox.new()
	world.modules("shapes/src").Name = "shapes"
	local holder, script = rbx.Instance.new("Folder"), rbx.Instance.new("LocalScript")
	holder.Name, holder.Parent = "StarterPlayerScripts", world.game:GetService("StarterPlayer")
	script.Name, script.Source, script.Parent = "Example", fs.readFile("shapes/example.client.luau"), holder
	world.join("Ana", 1)
	world.step(5)
	T.eq(world.errors[1], nil)
	local cost, count = { House = 184, Tree = 210 }, 0 -- the README names these numbers
	for _, part in world.game:GetService("Workspace"):GetChildren() do
		if cost[part.Name] then
			count += 1
			T.near(part.CFrame.Position.Y - part.Size.Y / 2, 0, 0.01)
			T.eq(world.triangles[part], cost[part.Name], part.Name)
		end
	end
	T.eq(count, 4)
end)
T.it("a thinned drawing keeps its size and sides, and has no more triangles than asked for", function()
	local world, Poly = fresh()
	local Thin = world.require(world.modules("shapes/src").Thin)
	local p = Poly.new(1)
	p:ball(C(0, 4, 0), V(4, 4, 4), WHITE, 2)
	p:turned(C(), { { 0, 0 }, { 1, 0 }, { 1, 4 } }, 8, WHITE)
	T.ok(#p.triangles > 300)
	for _, most in { 200, 60, 12 } do
		local few = Thin(p.triangles, most)
		T.ok(#few <= most and #few >= 4, `{#few} of {most}`)
		local low, high, out = math.huge, -math.huge, 0
		for _, t in few do
			low, high = math.min(low, t.a.Y, t.b.Y, t.c.Y), math.max(high, t.a.Y, t.b.Y, t.c.Y)
			local middle = (t.a + t.b + t.c) / 3
			if middle.Y > 1 then -- the ball: its facets look away from its middle
				out += if (t.b - t.a):Cross(t.c - t.a):Dot(middle - V(0, 4, 0)) > 0 then 1 else -1
			end
		end
		T.ok(out > 0 or most < 20, "the facets have turned round")
		T.ok(high - low > (if most < 20 then 4 else 6.5) and high - low < 8.5, `at {most} it is {high - low} high, it was 8`)
	end
	T.eq(Thin(p.triangles, 1000), p.triangles)
end)

return T.finish
