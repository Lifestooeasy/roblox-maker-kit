--!nonstrict
-- Check a model after import. Select it in Studio, then paste this into the Command Bar.
-- It prints size and settings, and puts a small red ball where the model's FRONT is.
-- Set TARGET_HEIGHT to a number of studs to resize the model, or leave nil to only look.
local TARGET_HEIGHT = nil

local Selection = game:GetService("Selection")
local target = Selection:Get()[1]
assert(target, "Select a Model or a MeshPart first")

if TARGET_HEIGHT then
	if target:IsA("Model") then
		target:ScaleTo(target:GetScale() * TARGET_HEIGHT / target:GetExtentsSize().Y)
	else
		target.Size *= TARGET_HEIGHT / target.Size.Y
	end
end

local size = if target:IsA("Model") then target:GetExtentsSize() else target.Size
print(("%s: width %.2f  height %.2f  depth %.2f studs"):format(target.Name, size.X, size.Y, size.Z))

local parts = target:GetDescendants()
table.insert(parts, target)
local meshes, loose, heavy = 0, 0, 0
for _, d in parts do
	if d:IsA("BasePart") then
		if not d.Anchored then
			loose += 1
		end
		if d:IsA("MeshPart") then
			meshes += 1
			if d.CollisionFidelity == Enum.CollisionFidelity.PreciseConvexDecomposition then
				heavy += 1
			end
			print(("  %s  collision %s  texture %s"):format(d.Name, d.CollisionFidelity.Name,
				if d.TextureID ~= "" or d:FindFirstChildOfClass("SurfaceAppearance") then "yes" else "none"))
		end
	end
end
print(("MeshParts %d, not anchored %d, precise collision %d"):format(meshes, loose, heavy))

local pivot = target:GetPivot()
local ball = Instance.new("Part")
ball.Name = "FRONT_MARKER_delete_me"
ball.Shape = Enum.PartType.Ball
ball.Size = Vector3.one * math.max(size.Y / 10, 0.3)
ball.Color = Color3.new(1, 0, 0)
ball.Anchored = true
ball.CanCollide = false
ball.Position = pivot.Position + pivot.LookVector * (size.Z / 2 + ball.Size.X)
ball.Parent = workspace
print("The red ball marks the front. The face should look at it. Delete the ball afterwards.")
