--!strict
-- Net.luau: a net of streets from lists of points. It finds where streets cross, and says where to put crosswalks and lamps. No Roblox.
--   local net = Net.new({ { { -60, 0 }, { 60, 0 } }, { { 0, -40 }, { 0, 40 }, { 40, 60 } } }, { wide = 10 })
--   net.nodes[i] = { x, z, links = { segment numbers } }     1 link: an end, 2: a bend, 3 or more: a crossing
--   net.segments[i] = { a, b, long, ux, uz }                  from node a to node b
--   Net.new({ Net.ring(5, 130) }, { wide = 14, round = 40 })  five streets that join into a ring; round: so many studs before a corner its bend begins
--   Net.bend(net, i)  -> { x, z, ux, uz } points along the middle of the round bend at node i, or nil      Net.length(net, segment) -> first, last: the straight part of it
--   Net.walks(net)  -> crosswalks { x, z, ux, uz }        Net.lamps(net, 24) -> { x, z, ux, uz } (ux, uz: towards the road)
local Net = {}

export type Node = { x: number, z: number, links: { number }, cut: number, round: boolean } -- cut: so many studs before and after it a car leaves its lane for the curve
export type Segment = { a: number, b: number, long: number, ux: number, uz: number }
export type Net = { nodes: { Node }, segments: { Segment }, wide: number }
export type Spot = { x: number, z: number, ux: number, uz: number }

local NEAR = 0.5 -- studs: so near, two points are one

function Net.new(streets: { { { number } } }, o: { wide: number?, round: number? }?): Net
	local net: Net = { nodes = {}, segments = {}, wide = if o and o.wide then o.wide else 10 }
	-- every straight piece, and where along it something else touches it
	local pieces = {}
	for _, street in streets do
		for i = 1, #street - 1 do
			local a, b = street[i], street[i + 1]
			table.insert(pieces, { a[1], a[2], b[1], b[2], cuts = { 0, 1 } })
		end
	end
	for _, p in pieces do
		local px, pz = p[3] - p[1], p[4] - p[2]
		local long2 = px * px + pz * pz
		for _, q in pieces do
			if p == q then
				continue
			end
			local qx, qz = q[3] - q[1], q[4] - q[2]
			local d = px * qz - pz * qx
			if math.abs(d) > 1e-9 then
				local t = ((q[1] - p[1]) * qz - (q[2] - p[2]) * qx) / d
				local s = ((q[1] - p[1]) * pz - (q[2] - p[2]) * px) / d
				local slack = NEAR / math.sqrt(qx * qx + qz * qz)
				if t > 0 and t < 1 and s >= -slack and s <= 1 + slack then
					table.insert(p.cuts, t)
				end
			end
		end
		assert(long2 > NEAR * NEAR, "two points of a street lie on each other")
	end
	local function node(x: number, z: number): number
		for i, n in net.nodes do
			if (n.x - x) ^ 2 + (n.z - z) ^ 2 <= NEAR * NEAR then
				return i
			end
		end
		table.insert(net.nodes, { x = x, z = z, links = {}, cut = net.wide * 0.6, round = false })
		return #net.nodes
	end
	local had: { [string]: boolean } = {}
	for _, p in pieces do
		table.sort(p.cuts)
		local last = node(p[1], p[2])
		for _, t in p.cuts do
			local at = node(p[1] + (p[3] - p[1]) * t, p[2] + (p[4] - p[2]) * t)
			local key = `{math.min(at, last)}-{math.max(at, last)}`
			if at ~= last and not had[key] then
				had[key] = true
				local a, b = net.nodes[last], net.nodes[at]
				local long = math.sqrt((b.x - a.x) ^ 2 + (b.z - a.z) ^ 2)
				table.insert(net.segments, { a = last, b = at, long = long, ux = (b.x - a.x) / long, uz = (b.z - a.z) / long })
				table.insert(a.links, #net.segments)
				table.insert(b.links, #net.segments)
			end
			last = at
		end
	end
	local round = o and o.round or 0
	for _, n in net.nodes do -- a bend gets its curve, as wide as the shorter street allows: two bends may share it
		if #n.links == 2 and round > n.cut then
			local s, r = net.segments[n.links[1]], net.segments[n.links[2]]
			if math.abs(s.ux * r.uz - s.uz * r.ux) > 0.02 then
				n.cut = math.max(n.cut, math.min(round, s.long * 0.45, r.long * 0.45))
				n.round = true
			end
		end
	end
	return net
end

-- One street that closes: a regular polygon. out: studs from the middle to the middle of each side. turn (radians): 0 = one side at the front (+z).
function Net.ring(sides: number, out: number, x: number?, z: number?, turn: number?): { { number } }
	assert(sides >= 3, "a ring has three sides or more")
	local street, far = {}, out / math.cos(math.pi / sides)
	for i = 0, sides do
		local a = (turn or 0) + (i % sides + 0.5) * 2 * math.pi / sides
		table.insert(street, { (x or 0) + math.sin(a) * far, (z or 0) + math.cos(a) * far })
	end
	return street
end

-- The round bend at a node, as points along its middle, one every `step` studs or less; ux, uz: the way it runs there. nil: no round bend here.
function Net.bend(net: Net, node: number, step: number?): { Spot }?
	local n = net.nodes[node]
	if not n.round then
		return nil
	end
	local function arm(i: number): (number, number) -- away from the node
		local s = net.segments[i]
		local way = if s.a == node then 1 else -1
		return s.ux * way, s.uz * way
	end
	local ax, az = arm(n.links[1])
	local bx, bz = arm(n.links[2])
	local out, parts = {}, math.max(4, math.ceil(2 * n.cut / (step or 3)))
	for i = 0, parts do -- a quadratic curve that is drawn towards the corner: the cars drive the same one
		local k = i / parts
		local p, q = (1 - k) * (1 - k) * n.cut, k * k * n.cut
		local hx, hz = -(1 - k) * ax + k * bx, -(1 - k) * az + k * bz
		local d = math.sqrt(hx * hx + hz * hz)
		table.insert(out, { x = n.x + ax * p + bx * q, z = n.z + az * p + bz * q, ux = hx / d, uz = hz / d })
	end
	return out
end

-- Where the straight part of a segment begins and ends, in studs from node a: a round bend takes the rest.
function Net.length(net: Net, segment: number): (number, number)
	local s = net.segments[segment]
	local a, b = net.nodes[s.a], net.nodes[s.b]
	return if a.round then a.cut else 0, s.long - (if b.round then b.cut else 0)
end

-- One crosswalk before each arm of a crossing, if the arm is long enough to have one.
function Net.walks(net: Net): { Spot }
	local out = {}
	for _, n in net.nodes do
		if #n.links >= 3 then
			for _, i in n.links do
				local s = net.segments[i]
				local far = net.wide / 2 + 2.5
				if s.long > far * 2 then
					local way = if net.nodes[s.a] == n then 1 else -1
					local ux, uz = s.ux * way, s.uz * way
					table.insert(out, { x = n.x + ux * far, z = n.z + uz * far, ux = ux, uz = uz })
				end
			end
		end
	end
	return out
end

-- Lamps every `every` studs, left and right in turn, none in a crossing or a round bend.
function Net.lamps(net: Net, every: number): { Spot }
	local out, side = {}, 1
	for i, s in net.segments do
		local a = net.nodes[s.a]
		local clear = net.wide / 2 + 2
		local first, last = Net.length(net, i)
		first, last = math.max(first, clear), math.min(last, s.long - clear)
		for far = first + (last - first) % every / 2, last, every do
			local off = (net.wide / 2 + 1) * side
			table.insert(out, { x = a.x + s.ux * far - s.uz * off, z = a.z + s.uz * far + s.ux * off, ux = s.uz * side, uz = -s.ux * side })
			side = -side
		end
	end
	return out
end

return Net
