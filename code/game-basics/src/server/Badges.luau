--!strict
-- Badges.luau: badges, for something somebody has done. SERVER ONLY.
--   local badges = Badges.new({ firstWin = 0 })     the id from the Creator Hub; 0 = there is none yet
--   badges.give(player, "firstWin")                 as often as you like: Roblox is asked once in a visit
local BadgeService = game:GetService("BadgeService")
local Badges = {}

function Badges.new(ids: { [string]: number })
	local done: { [Player]: { [string]: boolean } } = {}
	local badges = {}

	function badges.give(player: Player, name: string)
		local id = ids[name]
		assert(id, `there is no badge "{name}"`)
		local mine = done[player] or {}
		done[player] = mine
		if id == 0 or mine[name] then
			return
		end
		mine[name] = true
		local ok, why = pcall(function()
			if BadgeService:GetBadgeInfoAsync(id).IsEnabled and not BadgeService:UserHasBadgeAsync(player.UserId, id) then
				BadgeService:AwardBadgeAsync(player.UserId, id)
			end
		end)
		if not ok then
			mine[name] = nil -- the next time tries again
			warn(`[Badges] {name}: {why}`)
		end
	end

	function badges.forget(player: Player)
		done[player] = nil
	end
	return badges
end

return Badges
