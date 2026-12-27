--!nonstrict
-- find_faults: looks for two common faults in a Roblox world. License: MIT.
--   1. FLICKER: two faces in the same plane, facing the same way, overlapping ("z-fighting").
--   2. FLOATING: an anchored part that touches nothing (often a leftover, or a part moved by mistake).
-- How to use: paste all of it into Studio's Command Bar, in edit mode, and read the Output window.
-- It changes nothing. It checks block-shaped Parts only (not meshes, wedges, balls or unions),
-- so "0 found" does not prove the world is clean.

local ROOT = workspace -- or a folder: workspace.Map
local SAME_PLANE = 0.02 -- studs: faces closer than this count as the same plane
local MIN_OVERLAP = 1 -- square studs: smaller overlaps are ignored
local MAX_PRINT = 30

local function isBlock(p)
	if not p:IsA("Part") or p.Transparency >= 0.99 then
		return false
	end
	return p.Shape == Enum.PartType.Block
end

-- the six faces of a block: normal, centre, two edge directions with half lengths
local function faces(p)
	local cf, s = p.CFrame, p.Size
	local axes = { cf.RightVector, cf.UpVector, cf.LookVector }
	local half = { s.X / 2, s.Y / 2, s.Z / 2 }
	local out = {}
	for i = 1, 3 do
		local j, k = i % 3 + 1, (i + 1) % 3 + 1
		for _, sign in { 1, -1 } do
			local n = axes[i] * sign
			table.insert(out, {
				n = n,
				c = cf.Position + n * half[i],
				u = axes[j],
				v = axes[k],
				hu = half[j],
				hv = half[k],
			})
		end
	end
	return out
end

-- keep the part of a 2D polygon where point[axis] * sign <= limit
local function clip(poly, axis, sign, limit)
	local out = {}
	for i, a in poly do
		local b = poly[i % #poly + 1]
		local da, db = a[axis] * sign - limit, b[axis] * sign - limit
		if da <= 0 then
			table.insert(out, a)
		end
		if da * db < 0 then
			local t = da / (da - db)
			table.insert(out, { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t })
		end
	end
	return out
end

-- square studs that two faces share (0 when they are not in the same plane)
local function overlap(a, b)
	if a.n:Dot(b.n) < 0.9999 or math.abs(a.n:Dot(b.c - a.c)) > SAME_PLANE then
		return 0
	end
	local poly = {}
	for _, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do
		local d = b.c + b.u * (b.hu * q[1]) + b.v * (b.hv * q[2]) - a.c
		table.insert(poly, { d:Dot(a.u), d:Dot(a.v) })
	end
	poly = clip(poly, 1, 1, a.hu)
	poly = clip(poly, 1, -1, a.hu)
	poly = clip(poly, 2, 1, a.hv)
	poly = clip(poly, 2, -1, a.hv)
	local area = 0
	for i, p in poly do
		local q = poly[i % #poly + 1]
		area += p[1] * q[2] - q[1] * p[2]
	end
	return math.abs(area) / 2
end

local parts = {}
for _, p in ROOT:GetDescendants() do
	if isBlock(p) then
		local cf, s = p.CFrame, p.Size
		-- half width of the box around the (maybe turned) part, along world X
		local rx = (math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z) / 2
		table.insert(parts, { part = p, lo = cf.Position.X - rx, hi = cf.Position.X + rx, faces = faces(p) })
	end
end
table.sort(parts, function(a, b)
	return a.lo < b.lo
end)

local flicker = 0
for i, a in parts do
	if i % 200 == 0 then
		task.wait()
	end
	for j = i + 1, #parts do
		local b = parts[j]
		if b.lo > a.hi + SAME_PLANE then
			break
		end
		-- same colour and material look the same whichever face wins
		if a.part.Color == b.part.Color and a.part.Material == b.part.Material then
			continue
		end
		local worst = 0
		for _, fa in a.faces do
			for _, fb in b.faces do
				worst = math.max(worst, overlap(fa, fb))
			end
		end
		if worst > MIN_OVERLAP then
			flicker += 1
			if flicker <= MAX_PRINT then
				print(("FLICKER %.0f sq studs: %s  <->  %s"):format(worst, a.part:GetFullName(), b.part:GetFullName()))
			end
		end
	end
end

local function onTerrain(p)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local r = p.Size.Magnitude / 2
	-- ground just under (or around) the part
	return workspace:Raycast(p.CFrame.Position + Vector3.yAxis * r, Vector3.yAxis * -(2 * r + 0.5), params) ~= nil
end

local floating = 0
for _, a in parts do
	local p = a.part
	if p.Anchored then
		local near = workspace:GetPartBoundsInBox(p.CFrame, p.Size + Vector3.one * 0.2)
		local alone = true
		for _, other in near do
			if other ~= p then
				alone = false
				break
			end
		end
		if alone and not onTerrain(p) then
			floating += 1
			if floating <= MAX_PRINT then
				print("FLOATING " .. p:GetFullName())
			end
		end
	end
end

print(("find_faults: %d block parts checked, %d flicker pairs, %d floating"):format(#parts, flicker, floating))
