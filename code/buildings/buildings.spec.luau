local T = require("../tests/harness")
local Roblox = require("../tests/roblox")
local Sizes = require("./src/Sizes")
local Grow = require("./src/Grow")
local it, ok, eq, near = T.it, T.ok, T.eq, T.near

local world = Roblox.new()
local Poly = world.require(world.modules("shapes/src").Poly)
local Catalogue = world.require(world.modules("buildings/src").Catalogue)

local function drawn(name: string, level: number): any
	local p = Poly.new(1)
	Catalogue.draw(p, name, level)
	return p
end
local function box(p: any): (any, any)
	local lo, hi = p.triangles[1].a, p.triangles[1].a
	for _, t in p.triangles do
		for _, c in { t.a, t.b, t.c } do
			lo, hi = lo:Min(c), hi:Max(c)
		end
	end
	return lo, hi
end

it("twelve of them, three sizes each: more facets the nearer, and none too many", function()
	eq(#Catalogue.NAMES, 12)
	for _, name in Catalogue.NAMES do
		local a, b, c = #drawn(name, 1).triangles, #drawn(name, 2).triangles, #drawn(name, 3).triangles
		ok(a < b and b < c, `{name}: {a} {b} {c}`)
		ok(a <= 80, `{name}: far has {a}`)
		ok(c <= 2500, `{name}: near has {c}`)
	end
end)
it("all sizes stand on the ground and have about the same outline", function()
	for _, name in Catalogue.NAMES do
		local _, full = box(drawn(name, 3))
		for level = 1, 3 do
			local lo, hi = box(drawn(name, level))
			ok(math.abs(lo.Y) < 0.6, `{name} {level}: foot at {lo.Y}`)
			ok(hi.Y >= full.Y * 0.65, `{name} {level}: {hi.Y} of {full.Y}`)
		end
	end
end)
it("the size changes with the distance, and not to and fro at a border", function()
	eq(Sizes.level(10, 5), 3)
	eq(Sizes.level(100, 5), 2)
	eq(Sizes.level(500, 5), 1)
	eq(Sizes.level(61, 5, 3), 3)
	eq(Sizes.level(59, 5, 2), 2)
	eq(Sizes.level(80, 5, 3), 2)
	eq(Sizes.level(10, 5, 1), 3)
end)
it("growing starts and ends at 1, and swaps once", function()
	local a, b, c = Grow.pose(0)
	eq(a, 1)
	eq(b, 1)
	eq(c, false)
	local swaps, last = 0, false
	for i = 0, 90 do
		local tall, wide, there = Grow.pose(i / 60)
		ok(tall > 0.6 and tall < 1.45 and wide > 0.7 and wide < 1.3)
		swaps += if there ~= last then 1 else 0
		last = there
	end
	eq(swaps, 1)
	near((Grow.pose(Grow.LONG - 1e-6)), 1, 1e-3)
end)

it("a building site: the house comes out of the ground, stands exactly where it stood, and nothing is left over", function()
	local rbx = require("@lune/roblox")
	for _, torn in { false, true } do -- torn: the house is taken away in the middle
		local place = Roblox.new()
		local Site = place.require(place.modules("buildings/src").Site)
		local ground, house, lamp = place.game:GetService("Workspace"), rbx.Instance.new("Part"), rbx.Instance.new("Part")
		house.Anchored, house.CFrame, house.Parent = true, rbx.CFrame.new(5, 4, -7), ground
		lamp.Anchored, lamp.CFrame, lamp.Material, lamp.Transparency, lamp.Parent = true, rbx.CFrame.new(5, 6, -7), rbx.Enum.Material.Neon, 0.25, ground
		local function left(): number
			local n = 0
			for _, one in ground:GetChildren() do
				n += if one.Name == "Site" then 1 else 0
			end
			return n
		end
		local alive, done = true, 0
		place.spawn("client", Site.play, { parts = { house, lamp }, at = rbx.CFrame.new(5, 0, -7), wide = 8, deep = 6, tall = 8, parent = ground, alive = function()
			return alive
		end, done = function()
			done += 1
		end })
		place.step(0.5)
		near(house.CFrame.Y, -4, 1e-3) -- under the ground
		ok(left() >= 10, "a site stands there")
		eq(lamp.Transparency, 1)
		alive = not torn
		place.step(3)
		eq(place.errors[1], nil)
		near(house.CFrame.Y, 4, 1e-3)
		near(lamp.Transparency, 0.25, 1e-3)
		eq(left(), 0)
		eq(done, if torn then 0 else 1)
	end
	local Site = world.require(world.modules("buildings/src").Site)
	local last, most = 0, 0
	for t = 0, 2, 0.02 do
		local up, planks = Site.pose(t)
		ok(up - last < 0.12 and up - last > -0.02, "a jump")
		last, most = up, math.max(most, planks)
	end
	near(last, 1, 1e-6)
	eq(most, Site.PLANKS)
	eq(select(2, Site.pose(2)), 0)
end)

return T.finish
