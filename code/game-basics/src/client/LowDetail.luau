--!strict
-- LowDetail.luau: less work for a weak phone. Only on this device; nobody else sees a difference.
--   LowDetail.set(true)       no shadows, no particles, no trails, no glow. LowDetail.set(false) brings everything back as it was.
-- An effect that players need to see: give it the attribute Keep = true.
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local LowDetail = {}

local EFFECTS = { "ParticleEmitter", "Trail", "Smoke", "Fire", "Sparkles", "PostEffect" }
local was: { [any]: boolean } = setmetatable({} :: any, { __mode = "k" }) -- only what we have switched off
local shadows = true
local links: { RBXScriptConnection } = {}

local function off(thing: any)
	for _, class in EFFECTS do
		if thing:IsA(class) and thing.Enabled and not thing:GetAttribute("Keep") then
			was[thing], thing.Enabled = true, false
			return
		end
	end
end

function LowDetail.set(on: boolean)
	if on == (#links > 0) then
		return
	elseif on then
		shadows, Lighting.GlobalShadows = Lighting.GlobalShadows, false
		for _, place in { Workspace, Lighting } :: { Instance } do
			for _, thing in place:GetDescendants() do
				off(thing)
			end
			table.insert(links, place.DescendantAdded:Connect(off)) -- what comes later
		end
	else
		for _, link in links do
			link:Disconnect()
		end
		table.clear(links)
		Lighting.GlobalShadows = shadows
		for thing in was do
			thing.Enabled = true
		end
		table.clear(was)
	end
end

return LowDetail
