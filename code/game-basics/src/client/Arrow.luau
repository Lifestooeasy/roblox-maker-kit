--!strict
-- Arrow.luau: shows the way to a place: a line along the ground and a sign above the goal. On this device only.
--   Arrow.to(workspace.Shop.Door, "Shop", function() print("there") end)       a part, or a Vector3; the function is called on arrival
--   Arrow.stop()
-- One goal at a time: a second one takes the place of the first.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Arrow = {}
local NEAR = 8 -- studs: arrived

local current: { stop: () -> () }? = nil

function Arrow.stop()
	if current then
		current.stop()
		current = nil
	end
end

function Arrow.to(goal: BasePart | Vector3, text: string, arrived: (() -> ())?)
	Arrow.stop()
	local mark = Instance.new("Part") -- an invisible part at the goal; it holds the end of the line and the sign
	mark.Name, mark.Anchored, mark.Transparency, mark.Size = "ArrowGoal", true, 1, Vector3.one
	mark.CanCollide, mark.CanQuery, mark.CanTouch = false, false, false
	local there, here = Instance.new("Attachment"), Instance.new("Attachment")
	there.Parent, here.Name = mark, "ArrowStart"

	local line = Instance.new("Beam")
	line.Attachment0, line.Attachment1 = here, there
	line.Width0, line.Width1, line.FaceCamera, line.LightInfluence = 0.6, 0.6, true, 0
	line.Color, line.Transparency = ColorSequence.new(Color3.fromHex("FFD55A")), NumberSequence.new(0.2)
	line.Parent = mark

	local sign = Instance.new("BillboardGui")
	sign.Name, sign.AlwaysOnTop, sign.Size, sign.StudsOffsetWorldSpace = "Sign", true, UDim2.fromOffset(160, 40), Vector3.new(0, 6, 0)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size, label.Text = 1, UDim2.fromScale(1, 1), text
	label.TextColor3, label.TextStrokeTransparency, label.TextSize, label.Font = Color3.new(1, 1, 1), 0, 22, Enum.Font.BuilderSansExtraBold
	label.Parent, sign.Parent = sign, mark
	mark.Parent = Workspace

	local on = true
	current = { stop = function()
		on = false
		mark:Destroy()
		here:Destroy()
	end }
	task.spawn(function()
		while on do
			local at = if typeof(goal) == "Vector3" then goal else goal.CFrame.Position -- the goal may move
			mark.CFrame = CFrame.new(at)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root then
				here.Parent = root -- again and again: somebody who falls down gets a new body
				here.Position = Vector3.new(0, -2, 0)
				local way = root.CFrame.Position - at
				if Vector3.new(way.X, 0, way.Z).Magnitude < NEAR then
					Arrow.stop()
					if arrived then
						arrived()
					end
					return
				end
			end
			task.wait(0.2)
		end
	end)
end

return Arrow
