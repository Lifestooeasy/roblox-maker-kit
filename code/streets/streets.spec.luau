local T = require("../tests/harness")
local Net = require("./src/Net")
local Traffic = require("./src/Traffic")
local it, ok, eq, near = T.it, T.ok, T.eq, T.near

local CROSS = { { { -60, 0 }, { 60, 0 } }, { { 0, -50 }, { 0, 50 } } }
local TOWN = { { { -60, 0 }, { 60, 0 }, { 60, 60 }, { -60, 60 }, { -60, 0 } }, { { 0, 0 }, { 0, 60 } }, { { -60, 30 }, { 60, 30 } } }

local function degrees(net: any): { number }
	local out = { 0, 0, 0, 0 }
	for _, n in net.nodes do
		out[#n.links] += 1
	end
	return out
end

it("streets that cross are joined, ends and corners are found", function()
	local net = Net.new(CROSS)
	eq(#net.nodes, 5)
	eq(#net.segments, 4)
	eq(degrees(net)[4], 1)
	eq(degrees(net)[1], 4)
	local town = Net.new(TOWN)
	eq(degrees(town)[1], 0)
	eq(degrees(town)[2], 4) -- the corners
	eq(degrees(town)[4], 1) -- the middle
	eq(degrees(town)[3], 4) -- the T-pieces
end)
it("crosswalks stand on each arm of a crossing, lamps beside the road and not in it", function()
	local net = Net.new(CROSS)
	eq(#Net.walks(net), 4)
	local lamps = Net.lamps(net, 20)
	ok(#lamps > 4)
	for _, lamp in lamps do
		local off = math.min(math.abs(lamp.x), math.abs(lamp.z))
		near(off, net.wide / 2 + 1, 1e-6)
		ok(math.max(math.abs(lamp.x), math.abs(lamp.z)) > net.wide / 2 + 1)
	end
end)
it("cars drive on without jumps, never two in one spot, and none waits for ever", function()
	for seed = 1, 4 do
		local traffic = Traffic.new(Net.new(TOWN), { cars = 8, seed = seed })
		eq(#traffic.cars, 8)
		local last, driven = {}, {}
		for step = 1, 60 * 90 do
			Traffic.step(traffic, 1 / 60)
			for i, car in traffic.cars do
				local x, z = Traffic.at(traffic, car)
				if last[i] then
					local moved = math.sqrt((x - last[i][1]) ^ 2 + (z - last[i][2]) ^ 2)
					ok(moved < 1.5, `jump of {moved}`)
					driven[i] = (driven[i] or 0) + (if step > 60 * 60 then moved else 0)
				end
				last[i] = { x, z }
				for j = 1, i - 1 do
					local d = math.sqrt((x - last[j][1]) ^ 2 + (z - last[j][2]) ^ 2)
					ok(d > 2, `cars {i} and {j} in one spot, seed {seed}`)
				end
			end
		end
		for i = 1, 8 do
			ok(driven[i] > 10, `car {i} stands still, seed {seed}`)
		end
	end
end)
it("a car stops for somebody on the road and drives on afterwards", function()
	local there = false
	local traffic = Traffic.new(Net.new({ { { -100, 0 }, { 100, 0 } } }), { cars = 1, blocked = function(x)
		return there and math.abs(x) < 8
	end })
	there = true
	for _ = 1, 60 * 60 do
		Traffic.step(traffic, 1 / 60)
	end
	eq(traffic.cars[1].speed, 0)
	there = false
	for _ = 1, 120 do
		Traffic.step(traffic, 1 / 60)
	end
	ok(traffic.cars[1].speed > 5)
end)

return T.finish
