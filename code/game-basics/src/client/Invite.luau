--!strict
-- Invite.luau: Roblox's own window for inviting friends. On the device.
--   if not Invite.open("Come and play with me!") then messages.toast("Not possible here") end
local Players = game:GetService("Players")
local SocialService = game:GetService("SocialService")
local Invite = {}

-- Yields. false: this player, or this kind of device, cannot invite anybody now.
function Invite.open(message: string): boolean
	local player = Players.LocalPlayer
	local ok, may = pcall(function()
		return SocialService:CanSendGameInviteAsync(player)
	end)
	if not ok or not may then
		return false
	end
	local options = Instance.new("ExperienceInviteOptions")
	options.PromptMessage = message
	return (pcall(function()
		SocialService:PromptGameInvite(player, options)
	end))
end

return Invite
