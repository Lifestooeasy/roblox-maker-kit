--!strict
-- HideOthers.luau: other players become invisible, on this device only. They are still there: one can bump into them.
--   HideOthers.set(true)
local Players = game:GetService("Players")
local HideOthers = {}

local on = false
local was: { [any]: any } = setmetatable({} :: any, { __mode = "k" })

local function show(thing: any)
	if thing:IsA("BasePart") or thing:IsA("Decal") then
		thing.LocalTransparencyModifier = if on then 1 else 0
	elseif thing:IsA("Humanoid") then -- the name above the head
		if on then
			was[thing] = was[thing] or thing.DisplayDistanceType
			thing.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		elseif was[thing] then
			thing.DisplayDistanceType, was[thing] = was[thing], nil
		end
	elseif thing:IsA("BillboardGui") then
		if on and thing.Enabled then
			was[thing], thing.Enabled = true, false
		elseif not on and was[thing] then
			was[thing], thing.Enabled = nil, true
		end
	end
end
local function body(character: Instance)
	for _, thing in character:GetDescendants() do
		show(thing)
	end
	character.DescendantAdded:Connect(function(thing) -- hats arrive one by one
		if on then
			show(thing)
		end
	end)
end
local function come(player: Player)
	if player ~= Players.LocalPlayer then
		player.CharacterAdded:Connect(body)
		if player.Character then
			body(player.Character)
		end
	end
end

local started = false
function HideOthers.set(hide: boolean)
	if hide == on then
		return
	end
	on = hide
	if not started then
		started = true
		Players.PlayerAdded:Connect(come)
		for _, player in Players:GetPlayers() do
			come(player)
		end
		return
	end
	for _, player in Players:GetPlayers() do
		if player ~= Players.LocalPlayer and player.Character then
			for _, thing in player.Character:GetDescendants() do
				show(thing)
			end
		end
	end
end

return HideOthers
