--!strict
-- Ground.luau: the few questions about the world that he and the marks on the ground share.
--   local ground = Ground.new({ mine, ... })     things that never count as ground (the characters of all players never do)
--     ground:under(point, from?) -> Vector3     the ground below it: looked for from `from` (its height, 5 studs more), 60 down; nothing there: the point at that height
--   Ground.spot(world) -> Vector3?, size     the middle of the lower side of what `at` names (Vector3, Part, Model, Attachment, function), and half its width
local Ground = {}
Ground.__index = Ground
local Players = game:GetService("Players")

function Ground.new(mine: { Instance }): any
	local params = RaycastParams.new()
	params.FilterType, params.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
	return setmetatable({ params = params, mine = mine, asked = -1 }, Ground)
end
function Ground.under(self: any, point: Vector3, from: number?): Vector3
	if os.clock() - self.asked > 2 then -- who is here changes
		self.asked = os.clock()
		local list = table.clone(self.mine)
		for _, player in Players:GetPlayers() do
			if player.Character then
				table.insert(list, player.Character)
			end
		end
		self.params.FilterDescendantsInstances = list
	end
	local y = (from or point.Y) + 5
	local hit = workspace:Raycast(Vector3.new(point.X, y, point.Z), Vector3.new(0, -60, 0), self.params)
	return Vector3.new(point.X, if hit then hit.Position.Y else from or point.Y, point.Z)
end
function Ground.spot(world: any): (Vector3?, number)
	local at = if type(world) == "function" then world() else world
	if typeof(at) == "Vector3" then
		return at, 0
	elseif typeof(at) ~= "Instance" or not at:IsDescendantOf(workspace) then
		return nil, 0
	elseif at:IsA("Attachment") then
		return at.WorldPosition, 0
	elseif at:IsA("Model") then
		local frame, size = at:GetBoundingBox()
		return frame.Position - Vector3.new(0, size.Y / 2, 0), math.min(12, math.max(size.X, size.Z) / 2)
	elseif at:IsA("BasePart") then
		local size = at.Size
		return at.Position - Vector3.new(0, size.Y / 2, 0), math.min(12, math.max(size.X, size.Z) / 2)
	end
	return nil, 0
end
return Ground
