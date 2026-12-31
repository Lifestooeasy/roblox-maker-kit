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

it("streets join into a ring: every corner is a round bend without a kink", function()
	local net = Net.new({ Net.ring(5, 130) }, { wide = 14, round = 40 })
	eq(#net.nodes, 5)
	eq(#net.segments, 5)
	eq(degrees(net)[2], 5)
	for i, n in net.nodes do
		near(n.cut, 40, 1e-6)
		local points = Net.bend(net, i, 3) :: any
		for k = 2, #points do
			local a, b = points[k - 1], points[k]
			ok(a.ux * b.ux + a.uz * b.uz > math.cos(math.rad(8)), "a kink")
			ok(math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2) < 3.1, "a hole")
		end
		-- it begins and ends where the straight part of a street does
		for _, p in { points[1], points[#points] } do
			local least = math.huge
			for j, s in net.segments do
				local a, first, last = net.nodes[s.a], Net.length(net, j)
				for _, far in { first, last } do
					least = math.min(least, math.sqrt((a.x + s.ux * far - p.x) ^ 2 + (a.z + s.uz * far - p.z) ^ 2))
				end
			end
			near(least, 0, 1e-6)
		end
	end
	for _, s in net.segments do
		local a, b = net.nodes[s.a], net.nodes[s.b]
		near(math.sqrt(((a.x + b.x) / 2) ^ 2 + ((a.z + b.z) / 2) ^ 2), 130, 1e-6) -- `out` is to the middle of a side
	end
	eq(Net.bend(Net.new(CROSS, { round = 40 }), 1), nil) -- a crossing is not a bend
	local small = Net.new({ Net.ring(4, 20) }, { wide = 10, round = 40 })
	for _, n in small.nodes do
		ok(n.cut <= 20, "two bends share one street")
	end
end)
it("cars go round the ring in their lane, on the road, without a jerk", function()
	local net = Net.new({ Net.ring(5, 90) }, { wide = 12, round = 36 })
	local middle = {}
	for i, s in net.segments do
		local a, first, last = net.nodes[s.a], Net.length(net, i)
		for far = first, last do
			table.insert(middle, { a.x + s.ux * far, a.z + s.uz * far })
		end
	end
	for i in net.nodes do
		for _, p in Net.bend(net, i, 1) :: any do
			table.insert(middle, { p.x, p.z })
		end
	end
	local traffic = Traffic.new(net, { cars = 6 })
	eq(#traffic.cars, 6)
	local last, driven = {}, 0
	for step = 1, 60 * 60 do
		Traffic.step(traffic, 1 / 60)
		for i, car in traffic.cars do
			local x, z, yaw = Traffic.at(traffic, car)
			local had = last[i]
			if had then
				ok(math.sqrt((x - had[1]) ^ 2 + (z - had[2]) ^ 2) < 0.6, "a jump")
				ok(math.abs((yaw - had[3] + math.pi) % (2 * math.pi) - math.pi) < math.rad(2), "a jerk")
				driven += if i == 1 then math.sqrt((x - had[1]) ^ 2 + (z - had[2]) ^ 2) else 0
			end
			last[i] = { x, z, yaw }
			if step % 20 == 0 then
				local least = math.huge
				for _, p in middle do
					least = math.min(least, (p[1] - x) ^ 2 + (p[2] - z) ^ 2)
				end
				near(math.sqrt(least), net.wide / 4, 0.8)
			end
		end
	end
	ok(driven > 600, `only {driven} studs`) -- once round and more
end)

return T.finish
