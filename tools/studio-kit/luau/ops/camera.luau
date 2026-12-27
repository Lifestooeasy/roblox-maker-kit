-- op: frame a subject and set the camera. ARGS = { target=path | corners={{x,y,z}...}, view, fovDeg, ortho, padding, client=bool }
-- Returns the original camera (for restore), the plan, and the MEASURED on-screen bounds (WorldToViewportPoint).
local cam = workspace.CurrentCamera
local orig = { cf = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, type = cam.CameraType.Name }
local corners, axes
if ARGS.target then
	local inst = resolve(ARGS.target)
	if not inst then
		return HttpService:JSONEncode({ ok = false, err = "target not found: " .. ARGS.target })
	end
	local cf, size
	if inst:IsA("Model") then
		cf, size = inst:GetBoundingBox()
	elseif inst:IsA("BasePart") then
		cf, size = inst.CFrame, inst.Size
	elseif inst:IsA("Folder") or inst:IsA("WorldModel") then
		local parts = {}
		for _, d in inst:GetDescendants() do
			if d:IsA("BasePart") then table.insert(parts, d) end
		end
		if #parts == 0 then return HttpService:JSONEncode({ ok = false, err = "no parts under target" }) end
		local mn, mx = parts[1].Position, parts[1].Position
		for _, p in parts do
			local h = p.Size / 2
			mn = mn:Min(p.Position - h); mx = mx:Max(p.Position + h)
		end
		cf, size = CFrame.new((mn + mx) / 2), mx - mn
	else
		return HttpService:JSONEncode({ ok = false, err = "target is not a Model/BasePart/Folder: " .. inst.ClassName })
	end
	corners = Frame.boxCorners(cf.Position, cf.RightVector, cf.UpVector, -cf.LookVector, size)
	axes = { right = cf.RightVector, up = cf.UpVector, look = cf.LookVector }
	if ARGS.worldAxes then axes = nil end
else
	corners = {}
	for _, c in ARGS.corners do table.insert(corners, Vector3.new(c[1], c[2], c[3])) end
end
local vp = { x = cam.ViewportSize.X, y = cam.ViewportSize.Y }
local view = ARGS.view or "front"
if type(view) == "table" then view = Vector3.new(view[1], view[2], view[3]) end
local plan = Frame.fit({ corners = corners, axes = axes, view = view, fovDeg = ARGS.fovDeg, ortho = ARGS.ortho,
	padding = ARGS.padding, viewport = vp })
if ARGS.client then cam.CameraType = Enum.CameraType.Scriptable end
cam.FieldOfView = plan.fovDeg
cam.CFrame = CFrame.fromMatrix(plan.eye, plan.right, plan.up)
cam.Focus = CFrame.new(plan.target)
-- measure with the engine, not our maths
local minX, minY, maxX, maxY, behind = math.huge, math.huge, -math.huge, -math.huge, 0
local minZ, maxZ = math.huge, -math.huge
for _, c in corners do
	local p = cam:WorldToViewportPoint(c)
	if p.Z <= 0 then behind += 1 else
		minX, maxX = math.min(minX, p.X), math.max(maxX, p.X)
		minY, maxY = math.min(minY, p.Y), math.max(maxY, p.Y)
		minZ, maxZ = math.min(minZ, p.Z), math.max(maxZ, p.Z)
	end
end
local measured = Frame.summarize(minX, minY, maxX, maxY, behind, vp, minZ, maxZ)
local function v(x) return { math.floor(x.X * 100 + .5) / 100, math.floor(x.Y * 100 + .5) / 100, math.floor(x.Z * 100 + .5) / 100 } end
return HttpService:JSONEncode({ ok = measured.inFrame == true, orig = orig, viewport = { vp.x, vp.y },
	eye = v(plan.eye), lookAt = v(plan.target), fovDeg = plan.fovDeg, distance = plan.distance,
	predicted = plan.predicted, measured = measured })
