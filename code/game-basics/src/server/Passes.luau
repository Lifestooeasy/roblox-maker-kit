--!strict
-- Passes.luau: things bought once (passes). SERVER ONLY.
--   local passes = Passes.new({ vip = 0 })     the id from the Creator Hub; 0 = not on sale yet
--   passes.look(player)                        asks Roblox. When they come, and every few minutes: a free trial ends without a word
--   if passes.has(player, "vip") then ... end
-- Devices read player:GetAttribute("Pass_vip"). Do not write into the save what a pass gives: whoever loses the pass would keep it.
local MarketplaceService = game:GetService("MarketplaceService")
local Passes = {}

function Passes.new(ids: { [string]: number })
	local passes = {}

	function passes.look(player: Player)
		for name, id in ids do
			if id ~= 0 then
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
				end)
				if ok then -- no answer: what was known before stays
					player:SetAttribute("Pass_" .. name, owns)
				else
					warn(`[Passes] {name}: no answer ({owns})`)
				end
			end
		end
	end

	function passes.has(player: Player, name: string): boolean
		assert(ids[name], `there is no pass "{name}"`)
		return player:GetAttribute("Pass_" .. name) == true
	end

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player: Player, _id: number, bought: boolean)
		if bought then -- ask, do not believe: a free trial ends up here too
			passes.look(player)
		end
	end)
	return passes
end

return Passes
