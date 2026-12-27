--!strict
-- Camera framing math. Pure: uses only Vector3 arithmetic, so it runs in Studio and in Lune tests.
-- Frame.fit(opts) -> plan with eye/target/basis, FOV, and the PREDICTED on-screen bounds of the subject.
-- In Studio, frame_studio code sets the camera from the plan, then re-measures with WorldToViewportPoint.
--
-- opts = {
--   corners  = { Vector3 },            -- world-space points of the subject (8 bbox corners is typical)
--   axes     = { right=V3, up=V3, look=V3 }, -- subject orientation (model pivot axes); default world axes
--   view     = "front"|"back"|"left"|"right"|"top"|"bottom"|"threequarter"|"iso"| Vector3 (dir from subject to eye)
--   fovDeg   = number,                 -- vertical FOV (Roblox Camera.FieldOfView); default 70
--   ortho    = boolean,                -- near-orthographic: FOV forced to orthoFovDeg (default 2)
--   viewport = { x=number, y=number }, -- pixels
--   padding  = number,                 -- fraction of half-screen kept empty on the tight axis; default 0.08
-- }
local Frame = {}

local function v3(x: number, y: number, z: number): Vector3
	return Vector3.new(x, y, z)
end

local function dirFor(view: any, axes: any): Vector3
	local r, u, l = axes.right, axes.up, axes.look
	if typeof(view) == "Vector3" then
		return view.Unit
	elseif view == "front" then
		return l -- Roblox models face their LookVector; stand in front, look back at them
	elseif view == "back" then
		return -l
	elseif view == "right" then
		return r
	elseif view == "left" then
		return -r
	elseif view == "top" then
		return u
	elseif view == "bottom" then
		return -u
	elseif view == "threequarter" then
		return (l + r * 0.8 + u * 0.55).Unit
	elseif view == "iso" then
		return (l + r + u * 0.8165).Unit
	end
	error("unknown view " .. tostring(view))
end

-- Camera basis looking along `forward`, with screen-up as close to `upHint` as possible.
function Frame.basis(forward: Vector3, upHint: Vector3)
	local f = forward.Unit
	local right = f:Cross(upHint)
	if right.Magnitude < 1e-4 then
		right = f:Cross(v3(0, 0, -1))
	end
	right = right.Unit
	local up = right:Cross(f).Unit
	return { right = right, up = up, forward = f }
end

-- Project world point -> pixel coords for a pinhole camera (matches Roblox: vertical FOV, square pixels).
function Frame.project(p: Vector3, eye: Vector3, b: any, fovDeg: number, vp: any)
	local d = p - eye
	local z = d:Dot(b.forward)
	local tanV = math.tan(math.rad(fovDeg) / 2)
	local tanH = tanV * vp.x / vp.y
	if z <= 1e-6 then
		return nil
	end
	local nx = d:Dot(b.right) / (z * tanH)
	local ny = d:Dot(b.up) / (z * tanV)
	return (nx + 1) / 2 * vp.x, (1 - ny) / 2 * vp.y, z
end

function Frame.measure(corners: { Vector3 }, eye: Vector3, b: any, fovDeg: number, vp: any)
	local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
	local minZ, maxZ = math.huge, -math.huge
	local behind = 0
	for _, c in corners do
		local x, y, z = Frame.project(c, eye, b, fovDeg, vp)
		if x == nil then
			behind += 1
		else
			minX, maxX = math.min(minX, x), math.max(maxX, x)
			minY, maxY = math.min(minY, y :: number), math.max(maxY, y :: number)
			minZ, maxZ = math.min(minZ, z :: number), math.max(maxZ, z :: number)
		end
	end
	return Frame.summarize(minX, minY, maxX, maxY, behind, vp, minZ, maxZ)
end

-- Shared by the pure prediction and the Studio WorldToViewportPoint measurement.
function Frame.summarize(minX, minY, maxX, maxY, behind, vp, minZ, maxZ)
	local r = function(n: number): number
		return math.floor(n * 10 + 0.5) / 10
	end
	if behind > 0 or minX == math.huge then
		return { inFrame = false, behind = behind }
	end
	local inFrame = minX >= -0.5 and minY >= -0.5 and maxX <= vp.x + 0.5 and maxY <= vp.y + 0.5
	local w, h = maxX - minX, maxY - minY
	return {
		inFrame = inFrame,
		behind = 0,
		bounds = { r(minX), r(minY), r(maxX), r(maxY) },
		fill = r(100 * (w * h) / (vp.x * vp.y)) / 100, -- fraction of the screen the subject's bbox covers
		marginPx = r(math.min(minX, minY, vp.x - maxX, vp.y - maxY)),
		centerOffPx = { r((minX + maxX) / 2 - vp.x / 2), r((minY + maxY) / 2 - vp.y / 2) },
		-- perspective distortion across the subject: 0 = orthographic. >0.05 means visible foreshortening.
		depthRatio = if minZ and maxZ and minZ > 0 then r(100 * (maxZ / minZ - 1)) / 100 else nil,
	}
end

function Frame.fit(opts: any)
	local corners = opts.corners
	assert(corners and #corners > 0, "corners required")
	local vp = opts.viewport or { x = 1280, y = 720 }
	local axes = opts.axes or { right = v3(1, 0, 0), up = v3(0, 1, 0), look = v3(0, 0, -1) }
	local fov = if opts.ortho then (opts.orthoFovDeg or 2) else (opts.fovDeg or 70)
	local pad = opts.padding or 0.08
	local center = v3(0, 0, 0)
	for _, c in corners do
		center += c
	end
	center /= #corners
	local toEye = dirFor(opts.view or "front", axes)
	local upHint = if math.abs(toEye:Dot(axes.up)) > 0.98 then axes.look else axes.up
	local b = Frame.basis(-toEye, upHint)
	local tanV = math.tan(math.rad(fov) / 2)
	local tanH = tanV * vp.x / vp.y
	-- Closed form: camera at center - f*D. A corner with offsets (x, y, z) in camera space sits at depth D+z
	-- and is inside the padded frustum iff |x| <= k*tanH*(D+z) and |y| <= k*tanV*(D+z).
	local k = 1 - pad
	local function solve(aim: Vector3): number
		local D = 0
		for _, c in corners do
			local p = c - aim
			local x, y, z = p:Dot(b.right), p:Dot(b.up), p:Dot(b.forward)
			D = math.max(D, math.abs(x) / (k * tanH) - z, math.abs(y) / (k * tanV) - z, 0.5 - z)
		end
		return D
	end
	-- Perspective makes near corners look bigger, so an oblique box drifts off-centre. Re-aim a few times:
	-- shift the aim point by the screen-space offset of the projected bbox centre, then re-solve distance.
	local aim = center
	local D = solve(aim)
	local eye = aim - b.forward * D
	local predicted = Frame.measure(corners, eye, b, fov, vp)
	for _ = 1, 6 do
		if not predicted.centerOffPx then
			break
		end
		local ox, oy = predicted.centerOffPx[1], predicted.centerOffPx[2]
		if math.abs(ox) < 1 and math.abs(oy) < 1 then
			break
		end
		local depth = (center - eye):Dot(b.forward)
		aim = aim + b.right * (ox / (vp.x / 2) * tanH * depth) - b.up * (oy / (vp.y / 2) * tanV * depth)
		D = solve(aim)
		eye = aim - b.forward * D
		predicted = Frame.measure(corners, eye, b, fov, vp)
	end
	center = aim
	return {
		eye = eye,
		target = center,
		right = b.right,
		up = b.up,
		forward = b.forward,
		fovDeg = fov,
		distance = math.floor(D * 100 + 0.5) / 100,
		predicted = predicted,
	}
end

-- 8 corners of an oriented box given its center, axes and size (Model:GetBoundingBox() gives cf+size).
function Frame.boxCorners(center: Vector3, right: Vector3, up: Vector3, back: Vector3, size: Vector3): { Vector3 }
	local out = {}
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				table.insert(out, center + right * (sx * size.X / 2) + up * (sy * size.Y / 2) + back * (sz * size.Z / 2))
			end
		end
	end
	return out
end

return Frame
