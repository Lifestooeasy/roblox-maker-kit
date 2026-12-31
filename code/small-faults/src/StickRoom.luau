--!strict
-- StickRoom.luau: on a phone Roblox shows the room its thumbstick works in as a black field at the left, with the first touch of every visit. Beside your own buttons that looks like a fault.
--   StickRoom.watch(player.PlayerGui)      once, on the device
-- Its fading writes BackgroundTransparency in every frame, so that is left alone: a gradient that is clear hides the field itself. The stick and its touches stay as they are.
local StickRoom = {}
local ROOM = "DynamicThumbstickFrame" -- Roblox's name for it (PlayerModule). Should they rename it, the field is back and nothing breaks

local function clear(o: Instance)
	if o.Name == ROOM and o:IsA("Frame") and not o:FindFirstChild("Clear") then
		local none = Instance.new("UIGradient")
		none.Name, none.Transparency, none.Parent = "Clear", NumberSequence.new(1), o
	end
end
function StickRoom.watch(gui: Instance): RBXScriptConnection
	for _, o in gui:GetDescendants() do
		clear(o)
	end
	return gui.DescendantAdded:Connect(clear)
end
return StickRoom
