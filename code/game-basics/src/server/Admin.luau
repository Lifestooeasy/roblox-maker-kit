--!strict
-- Admin.luau: commands in the chat for yourself while you test: /coins 100. SERVER ONLY. Off until you say `on = true`.
--   Admin.start({ on = false, commands = { coins = function(player, words) print(words[1]) end } })      words: what stands behind the command
-- Only for the owner of the place. If a group owns it: the owner of the group. Nobody else sees that the commands exist.
local GroupService = game:GetService("GroupService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TextChatService = game:GetService("TextChatService")
local Admin = {}

export type Env = { on: boolean, commands: { [string]: (player: Player, words: { string }) -> () } }

function Admin.isOwner(player: Player): boolean
	if RunService:IsStudio() then
		return true -- whoever has the place open in Studio can change everything anyway
	elseif game.CreatorId == 0 then
		return false
	elseif game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, owner = pcall(function()
		return GroupService:GetGroupInfoAsync(game.CreatorId).Owner.Id
	end)
	return ok and owner == player.UserId
end

function Admin.start(env: Env)
	if not env.on then
		return
	end
	for name, run in env.commands do
		local command: any = Instance.new("TextChatCommand")
		command.Name, command.PrimaryAlias, command.AutocompleteVisible = "Admin_" .. name, "/" .. name, false
		command.Triggered:Connect(function(source: TextSource, text: string)
			local player = Players:GetPlayerByUserId(source.UserId)
			local words = string.split(string.gsub(text, "%s+", " ") :: any, " ")
			if player and string.lower(words[1]) == "/" .. string.lower(name) and Admin.isOwner(player) then -- "/coinsx" is another command
				table.remove(words, 1)
				run(player, words)
				print(`[Admin] {player.Name}: {text}`)
			end
		end)
		command.Parent = TextChatService
	end
end

return Admin
