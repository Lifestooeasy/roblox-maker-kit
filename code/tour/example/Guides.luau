--!strict
-- Guides.luau: the two kinds of guide. Each function returns what Stage.new wants as `figure`.
--   drawn      picture sheets. Without any pictures the kit draws a round stand-in by itself: that is what you see here
--   ball       a real body: a ball with eyes, made of parts. Your own model goes in the same place
local Guides = {}
local HIGH, WIDE = 3.4, 3.4 -- studs

function Guides.drawn(): any
	return nil -- with pictures of your own:
	--[[ return { name = "Dot", cell = 256, row = 4, foot = 0.04, wide = 0.8, sheets = { one = "rbxassetid://YOUR_PICTURE_ID" }, motions = {
		idle = { sheet = "one", cells = { 0, 1 }, rate = 2 }, run = { sheet = "one", cells = { 4, 5, 6, 7 }, rate = 12 } } } ]]
end

-- a round part whose sides may differ: so the ball can be squashed
local function round(name: string, colour: Color3, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name, part.Color, part.Material = name, colour, Enum.Material.SmoothPlastic
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = part
	part.Parent = parent
	return part
end
local function ball(parent: Instance, also: Instance?): any -- also: what has to go with him
	local model = Instance.new("Model")
	model.Name = "Ball"
	local body = round("Body", Color3.fromHex("FF9F45"), model)
	local eyes = { round("Left", Color3.fromHex("20232E"), model), round("Right", Color3.fromHex("20232E"), model) }
	local mouth = round("Mouth", Color3.fromHex("8C2F39"), model)
	model.Parent = parent
	local doll = {}
	function doll.pose(_, o: any) -- every frame: the kit says where he is, which way he looks, how squashed he is
		local w, h = WIDE * o.size * (1 + o.wide), HIGH * o.size * (1 + o.tall)
		local feet = CFrame.new((o.at or Vector3.zero) + Vector3.new(0, o.up or 0, 0)) * CFrame.Angles(0, o.yaw, 0) * CFrame.Angles(0, 0, math.rad(o.roll))
		body.Size, body.CFrame = Vector3.new(w, h, w), feet * CFrame.new(0, h / 2, 0)
		local shut = o.t % 3.1 > 3 -- he blinks
		for i, eye in eyes do
			eye.Size = Vector3.new(w * 0.13, h * (if shut then 0.03 else 0.2), w * 0.1)
			eye.CFrame = feet * CFrame.new((i - 1.5) * w * 0.34, h * 0.62, -w * 0.43) -- his face is along -Z
		end
		mouth.Size = Vector3.new(w * 0.2, h * (0.03 + 0.16 * o.mouth), w * 0.1)
		mouth.CFrame = feet * CFrame.new(0, h * 0.4, -w * 0.46)
	end
	function doll.show(_, on: boolean)
		model.Parent = if on then parent else nil
	end
	function doll.destroy()
		model:Destroy()
		if also then
			also:Destroy()
		end
	end
	return doll
end
function Guides.ball(): any
	return { name = "Dot", wide = 1, body = {
		high = HIGH,
		model = function(folder: Instance) -- in the world
			return ball(folder)
		end,
		view = function(parent: Instance) -- on the screen: a small view with a camera in front of him, his feet on its lower edge
			local view, camera = Instance.new("ViewportFrame"), Instance.new("Camera")
			view.Size, view.BackgroundTransparency, view.Ambient = UDim2.fromScale(1, 1), 1, Color3.new(0.8, 0.8, 0.8)
			camera.FieldOfView = 10
			camera.CFrame = CFrame.lookAt(Vector3.new(0, HIGH / 2, -HIGH / 2 / math.tan(math.rad(5)) - WIDE / 2), Vector3.new(0, HIGH / 2, 0))
			camera.Parent, view.CurrentCamera, view.Parent = view, camera, parent
			return ball(view, view)
		end,
	} }
end
return Guides
