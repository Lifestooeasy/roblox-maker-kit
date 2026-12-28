--!strict
-- Net.luau: a net of streets from lists of points. It finds where streets cross, and says where to put crosswalks and lamps. No Roblox.
--   local net = Net.new({ { { -60, 0 }, { 60, 0 } }, { { 0, -40 }, { 0, 40 }, { 40, 60 } } }, { wide = 10 })
--   net.nodes[i] = { x, z, links = { segment numbers } }     1 link: an end, 2: a bend, 3 or more: a crossing
--   net.segments[i] = { a, b, long, ux, uz }                  from node a to node b
--   Net.walks(net)  -> crosswalks { x, z, ux, uz }        Net.lamps(net, 24) -> { x, z, ux, uz } (ux, uz: towards the road)
local Net = {}

export type Node = { x: number, z: number, links: { number } }
export type Segment = { a: number, b: number, long: number, ux: number, uz: number }
export type Net = { nodes: { Node }, segments: { Segment }, wide: number }
export type Spot = { x: number, z: number, ux: number, uz: number }

local NEAR = 0.5 -- studs: so near, two points are one

function Net.new(streets: { { { number } } }, o: { wide: number? }?): Net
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
		table.insert(net.nodes, { x = x, z = z, links = {} })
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
	return net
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

-- Lamps every `every` studs, left and right in turn, none in a crossing.
function Net.lamps(net: Net, every: number): { Spot }
	local out, side = {}, 1
	for _, s in net.segments do
		local a = net.nodes[s.a]
		local clear = net.wide / 2 + 2
		for far = clear + (s.long - 2 * clear) % every / 2, s.long - clear, every do
			local off = (net.wide / 2 + 1) * side
			table.insert(out, { x = a.x + s.ux * far - s.uz * off, z = a.z + s.uz * far + s.ux * off, ux = s.uz * side, uz = -s.ux * side })
			side = -side
		end
	end
	return out
end

return Net
