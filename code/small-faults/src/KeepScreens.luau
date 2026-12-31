--!strict
-- KeepScreens.luau: after a fall Roblox empties PlayerGui and copies StarterGui in again: screens made by a script are gone, or your script holds dead buttons.
--   KeepScreens.start(player.PlayerGui)      on the device, before the first screen is made
local StarterGui = game:GetService("StarterGui")
local KeepScreens = {}

local function keep(o: Instance)
	if o:IsA("LayerCollector") then -- ScreenGui, BillboardGui, SurfaceGui
		o.ResetOnSpawn = false
	end
end
function KeepScreens.start(gui: Instance): RBXScriptConnection
	local starter: any = StarterGui
	starter.ResetPlayerGuiOnSpawn = false
	for _, o in gui:GetChildren() do
		keep(o)
	end
	return gui.ChildAdded:Connect(keep)
end
return KeepScreens
