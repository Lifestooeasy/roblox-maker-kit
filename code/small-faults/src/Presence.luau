--!strict
-- Presence.luau: is the player really here? They can be in the server while they still load or see an ad of Roblox's before the game. A round that starts then runs without them. SERVER.
--   if Presence.wait(player, 60) then startRound(player) end      true: here. false: left, or not here after 60 seconds. Yields
-- Player.Presence is Loading, then Connected. Where an engine does not know it yet, everybody counts as here.
local Presence = {}

function Presence.here(player: Player): boolean
	local ok, now = pcall(function()
		return (player :: any).Presence
	end)
	return not ok or now == nil or now == (Enum :: any).PlayerPresence.Connected
end
function Presence.wait(player: Player, most: number?): boolean
	local till = os.clock() + (most or 60)
	while player.Parent and not Presence.here(player) and os.clock() < till do
		task.wait(0.25)
	end
	return player.Parent ~= nil and Presence.here(player)
end
return Presence
