-- fight.luau: faces that look the same way, lie in nearly the same plane and overlap in another colour. A camera cannot tell which is in front,
-- so they flicker. Works on box parts (Part with shape Block, turned any way); other shapes are left out.
--   Fight.find(parts, { seen = 150 }) -> { { a, b, normal, gap, area, between } }, the largest first
--   Fight.mend(parts, { seen = 150 }) -> how many faces were lifted, what is left
-- Faces that look down are left alone (nobody stands under the floor): below = true looks at them too.
local rbx = require("@lune/roblox")
local Vector3, CFrame, Enum = rbx.Vector3, rbx.CFrame, rbx.Enum

local Fight = {}
-- ASSUMED, not measured for every device: from this many studs away a camera tells two planes apart from `gap` studs on,
-- and nobody notices less than `area` square studs of flicker.
Fight.SEEN = { [60] = { gap = 0.03, area = 0.05 }, [150] = { gap = 0.08, area = 0.3 }, [300] = { gap = 0.2, area = 1.2 } }

local AXES = { "X", "Y", "Z" }

local function top(part: any): any -- the model or folder right under Workspace (or the root): neighbouring pieces of land are two of these
	local at = part
	while at.Parent and at.Parent.ClassName ~= "Workspace" and at.Parent.ClassName ~= "DataModel" do
		at = at.Parent
	end
	return at
end

function Fight.boxes(parts: { any }): { any }
	local out = {}
	for _, p in parts do
		if p.ClassName ~= "Terrain" and (p:IsA("SpawnLocation") or p:IsA("Seat") or p:IsA("VehicleSeat") or (p.ClassName == "Part" and p.Shape == Enum.PartType.Block)) and p.Transparency < 0.95 then
			local cf, size = p.CFrame, p.Size
			local box = { part = p, cf = cf, half = { X = size.X / 2, Y = size.Y / 2, Z = size.Z / 2 }, axis = { X = cf.RightVector, Y = cf.UpVector, Z = -cf.LookVector } }
			local reach = Vector3.zero
			for _, a in AXES do
				local v = box.axis[a] * box.half[a]
				reach += Vector3.new(math.abs(v.X), math.abs(v.Y), math.abs(v.Z))
			end
			box.lo, box.hi = cf.Position - reach, cf.Position + reach
			table.insert(out, box)
		end
	end
	return out
end

local function faces(box: any): { any }
	local out = {}
	for i, a in AXES do
		local b, c = AXES[i % 3 + 1], AXES[(i + 1) % 3 + 1]
		for _, way in { 1, -1 } do
			local n = box.axis[a] * way
			local mid = box.cf.Position + n * box.half[a]
			local u, v = box.axis[b] * box.half[b], box.axis[c] * box.half[c]
			table.insert(out, { box = box, axis = a, way = way, n = n, d = n:Dot(mid), corners = { mid + u + v, mid - u + v, mid - u - v, mid + u - v } })
		end
	end
	return out
end

-- The part of polygon A inside rectangle B, both flattened into the plane (Sutherland and Hodgman).
local function clip(a: { any }, b: { any }): { any }
	local function turn(p, q, r)
		return (q[1] - p[1]) * (r[2] - p[2]) - (q[2] - p[2]) * (r[1] - p[1])
	end
	local way = if turn(b[1], b[2], b[3]) >= 0 then 1 else -1
	local out = a
	for i = 1, #b do
		local p, q = b[i], b[i % #b + 1]
		local from = out
		out = {}
		for j = 1, #from do
			local s, e = from[j], from[j % #from + 1]
			local ds, de = turn(p, q, s) * way, turn(p, q, e) * way
			if ds >= 0 then
				table.insert(out, s)
			end
			if ds * de < 0 then
				local t = ds / (ds - de)
				table.insert(out, { s[1] + (e[1] - s[1]) * t, s[2] + (e[2] - s[2]) * t })
			end
		end
		if #out == 0 then
			break
		end
	end
	return out
end

local function area(poly: { any }): number
	local sum = 0
	for i = 1, #poly do
		local p, q = poly[i], poly[i % #poly + 1]
		sum += p[1] * q[2] - q[1] * p[2]
	end
	return math.abs(sum) / 2
end

local function inside(box: any, p: any): boolean
	local rel = p - box.cf.Position
	for _, a in AXES do
		if math.abs(rel:Dot(box.axis[a])) > box.half[a] - 1e-4 then
			return false
		end
	end
	return true
end

local function differ(a: any, b: any): boolean
	local x, y = a.Color, b.Color
	return math.abs(x.R - y.R) + math.abs(x.G - y.G) + math.abs(x.B - y.B) > 0.08 or a.Material ~= b.Material or math.abs(a.Transparency - b.Transparency) > 0.1
end

local function pairsOf(boxes: { any }, seen: any): { any }
	local CELL = 16
	local cells, huge = {}, {}
	for i, b in boxes do
		local x0, x1 = (b.lo.X - 1) // CELL, (b.hi.X + 1) // CELL
		local z0, z1 = (b.lo.Z - 1) // CELL, (b.hi.Z + 1) // CELL
		if (x1 - x0 + 1) * (z1 - z0 + 1) > 256 then
			table.insert(huge, i)
		else
			for x = x0, x1 do
				for z = z0, z1 do
					local key = x .. " " .. z
					cells[key] = cells[key] or {}
					table.insert(cells[key], i)
				end
			end
		end
	end
	local near, done = {}, {}
	local function meet(i, j)
		if i > j then
			i, j = j, i
		end
		local key = i * 1000003 + j
		if i == j or done[key] then
			return
		end
		done[key] = true
		local a, b = boxes[i], boxes[j]
		local g = seen.gap
		if a.lo.X <= b.hi.X + g and b.lo.X <= a.hi.X + g and a.lo.Y <= b.hi.Y + g and b.lo.Y <= a.hi.Y + g and a.lo.Z <= b.hi.Z + g and b.lo.Z <= a.hi.Z + g then
			table.insert(near, { a, b })
		end
	end
	for _, list in cells do
		for m = 1, #list do
			for n = m + 1, #list do
				meet(list[m], list[n])
			end
		end
	end
	for _, i in huge do
		for j = 1, #boxes do
			meet(i, j)
		end
	end
	return near
end

local function scan(boxes: { any }, seen: any, below: boolean?): { any }
	local found = {}
	local near = pairsOf(boxes, seen)
	local around: { [any]: { any } } = {} -- what touches a box, to see whether a face is buried
	for _, pair in near do
		local a, b = pair[1], pair[2]
		around[a], around[b] = around[a] or {}, around[b] or {}
		table.insert(around[a], b)
		table.insert(around[b], a)
	end
	for _, pair in near do
		local a, b = pair[1], pair[2]
		if not differ(a.part, b.part) then
			continue
		end
		for _, fa in faces(a) do
			for _, fb in faces(b) do
				if (not below and fa.n.Y < -0.7) or fa.n:Dot(fb.n) < 0.9999 or math.abs(fa.d - fb.d) >= seen.gap - 1e-4 then
					continue
				end
				local u = (fa.corners[1] - fa.corners[2]).Unit
				local v = fa.n:Cross(u)
				local function flat(corners)
					local out = {}
					for _, p in corners do
						table.insert(out, { p:Dot(u), p:Dot(v) })
					end
					return out
				end
				local shared = clip(flat(fa.corners), flat(fb.corners))
				if #shared < 3 or area(shared) < seen.area then
					continue
				end
				-- buried: just in front of the shared piece there is some box all over
				local cx, cy = 0, 0
				for _, p in shared do
					cx, cy = cx + p[1] / #shared, cy + p[2] / #shared
				end
				local front = math.max(fa.d, fb.d) + 0.02
				local samples = { { cx, cy } }
				for _, p in shared do
					table.insert(samples, { p[1] + (cx - p[1]) * 0.05, p[2] + (cy - p[2]) * 0.05 })
				end
				local open = false
				for _, s in samples do
					local p = u * s[1] + v * s[2] + fa.n * front
					local covered = false
					for _, other in { around[a], around[b] } do
						for _, o in other do
							covered = covered or (o.part.Transparency < 0.05 and inside(o, p))
						end
					end
					if not covered then
						open = true
						break
					end
				end
				if open then
					table.insert(found, { a = a, b = b, fa = fa, fb = fb, area = area(shared), gap = fa.d - fb.d, at = u * cx + v * cy + fa.n * fa.d, between = top(a.part) ~= top(b.part) })
				end
			end
		end
	end
	table.sort(found, function(x, y)
		return x.area > y.area
	end)
	return found
end

local function setting(o: any): any
	local seen = (o and o.seen) or 150
	return assert(Fight.SEEN[seen], `seen is 60, 150 or 300 (studs), not {seen}`)
end

local function report(found: { any }): { any }
	local out = {}
	for _, f in found do
		table.insert(out, { a = f.a.part, b = f.b.part, normal = f.fa.n, gap = math.abs(f.gap), area = f.area, at = f.at, between = f.between })
	end
	return out
end

function Fight.find(parts: { any }, o: any?): { any }
	return report(scan(Fight.boxes(parts), setting(o), o and o.below))
end

-- One face grows outwards until it is clearly in front: the one that already is, else the smaller part's. Nothing else moves.
function Fight.mend(parts: { any }, o: any?): (number, { any })
	local seen = setting(o)
	local lifted = 0
	for _ = 1, 9 do
		local found = scan(Fight.boxes(parts), seen, o and o.below)
		if #found == 0 then
			return lifted, {}
		end
		local moved = {}
		for _, f in found do
			if moved[f.a.part] or moved[f.b.part] then
				continue -- measured anew in the next round
			end
			local front, back = f.fa, f.fb
			local function volume(face)
				local s = face.box.part.Size
				return s.X * s.Y * s.Z
			end
			if f.gap < -1e-4 or (math.abs(f.gap) <= 1e-4 and volume(f.fa) > volume(f.fb)) then
				front, back = back, front
			end
			local part, axis = front.box.part, front.axis
			local by = seen.gap + 0.01 - math.abs(f.gap)
			local cf, size = part.CFrame, part.Size
			part.Size = size + Vector3.new(if axis == "X" then by else 0, if axis == "Y" then by else 0, if axis == "Z" then by else 0)
			part.CFrame = cf + front.n * (by / 2)
			moved[part] = true
			lifted += 1
		end
	end
	return lifted, Fight.find(parts, o)
end

return Fight
