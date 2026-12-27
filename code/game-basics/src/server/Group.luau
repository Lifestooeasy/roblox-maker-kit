--!strict
-- Group.luau: a thank-you for members of your group (Roblox calls it community), once for each player. SERVER ONLY.
--   if Group.thank(player, saved, 0) then saved.coins += 500 end      0: the id of your group, the number in its address
-- Yields. Roblox remembers the answer for as long as somebody is on this server: who joins the group now is thanked at the next visit. Say so on the button.
local Group = {}

function Group.thank(player: Player, saved: any, groupId: number): boolean
	if groupId == 0 or saved.groupThanked then
		return false
	end
	local ok, isMember = pcall(function()
		return player:IsInGroupAsync(groupId)
	end)
	if not ok or not isMember or saved.groupThanked then -- asked twice at once: the second one comes too late
		return false
	end
	saved.groupThanked = true
	return true
end

return Group
