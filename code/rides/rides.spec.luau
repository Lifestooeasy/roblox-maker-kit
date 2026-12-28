local T = require("../tests/harness")
local rbx = require("@lune/roblox")
local Route = require("./src/Route")
local it, ok, eq, near = T.it, T.ok, T.eq, T.near

local function square(o: any?): any
	return Route.new({ { 0, 0 }, { 40, 0 }, { 40, 40 }, { 0, 40 } }, o or { speed = 10, wait = 4, stops = { 1, 3 } })
end

it("it waits at its stops and is there again after one round", function()
	local route = square()
	local x, z, _, stop = Route.at(route, 1)
	eq(stop, 1)
	eq(route.length, 160)
	near(route.period, 2 * (4 + 80 * 1.5 / 10), 1e-6)
	local x2, z2, _, stop2 = Route.at(route, 1 + route.period)
	near(x, x2, 1e-6)
	near(z, z2, 1e-6)
	eq(stop2, 1)
	local _, _, _, third = Route.at(route, 4 + 12 + 1)
	eq(third, 3)
end)
it("it never jumps, never goes backwards and never faster than its speed", function()
	local route = square()
	local x, z = Route.at(route, 0)
	local far = Route.far(route, 0)
	for i = 1, route.period * 60 - 1 do
		local nx, nz = Route.at(route, i / 60)
		ok(math.sqrt((nx - x) ^ 2 + (nz - z) ^ 2) <= 10 / 60 + 1e-6, "too far in one frame")
		local now = Route.far(route, i / 60)
		ok((now - far) % route.length < 1, "backwards")
		x, z, far = nx, nz, now
	end
end)
it("the front looks where it goes", function()
	local route = square({ speed = 10, wait = 2 })
	local _, _, yaw = Route.at(route, 2 + route.period * 0.1)
	local look = rbx.CFrame.Angles(0, yaw, 0).LookVector
	near(look.X, 1, 1e-6)
	near(look.Z, 0, 1e-6)
end)
it("a hop starts and ends on its points and is high in the middle", function()
	local _, a = Route.hop(0, 0, 0, 0, 10, 2, 0, 3)
	local x, b = Route.hop(0.5, 0, 0, 0, 10, 2, 0, 3)
	local x1, c = Route.hop(2, 0, 0, 0, 10, 2, 0, 3)
	eq(a, 0)
	near(b, 4, 1e-6)
	near(x, 5, 1e-6)
	eq(c, 2)
	eq(x1, 10)
end)
it("whoever is over the deck is taken along, moved and turned; others are not", function()
	-- the sums of Carry with the CFrames of lune
	local source = require("@lune/fs").readFile("rides/src/Carry.luau")
	local luau = require("@lune/luau")
	local Carry = luau.load(source, { environment = { Vector3 = rbx.Vector3, CFrame = rbx.CFrame, math = math } })()
	local C, V = rbx.CFrame.new, rbx.Vector3.new
	local deck: any = { CFrame = C(0, 1, 0), Size = V(6, 1, 10) }
	local root: any = { CFrame = C(2, 4, 0), Position = V(2, 4, 0) }
	local character: any = { FindFirstChild = function()
		return root
	end }
	local carry = Carry.new(deck)
	deck.CFrame = C(5, 1, 0) * rbx.CFrame.Angles(0, math.pi / 2, 0)
	eq(carry(character), true)
	near(root.CFrame.X, 5, 1e-5)
	near(root.CFrame.Z, -2, 1e-5)
	root.Position = V(50, 4, 0)
	eq(carry(character), false)
end)

return T.finish
