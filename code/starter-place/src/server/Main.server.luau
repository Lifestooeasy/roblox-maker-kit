--!strict
-- Main.server.luau: the server owns the coins. A device only says "I have pressed"; it never says how many coins there are.
-- What a player may see of their save is written onto the Player as attributes: Save ("loading", "ready", "refused") and Coins. Roblox carries
-- attributes from the server to the devices, and never back.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Saves = require(ServerScriptService.saves.Saves)
local MemoryStore = require(ServerScriptService.saves.MemoryStore)
local RobloxStore = require(ServerScriptService.saves.RobloxStore)
local Live = require(ServerScriptService.live.Live)
local FromConfigs = require(ServerScriptService.live.FromConfigs)
local Numbers = require(script.Parent.Numbers)
local SaveShape = require(script.Parent.SaveShape)

local live = Live.new(Numbers :: any, FromConfigs)
local saves = Saves.new({
	store = if RunService:IsStudio() then MemoryStore.new() else RobloxStore.new("Saves"), -- Studio forgets everything, and can break nothing
	shape = SaveShape,
	wait = task.wait,
	spawn = task.spawn,
})

local function join(player: Player)
	player:SetAttribute("Save", "loading")
	local saved = saves:join(player.UserId) -- waits until it is there
	if saved then
		player:SetAttribute("Coins", saved.coins)
	end
	player:SetAttribute("Save", saves:state(player.UserId))
end

local window: { [Player]: { from: number, count: number } } = {}
local function tooFast(player: Player): boolean
	local now, w = os.clock(), window[player]
	if not w or now - w.from >= 1 then
		window[player] = { from = now, count = 1 }
		return false
	end
	w.count += 1
	return w.count > live:get("press.most")
end

ReplicatedStorage.Press.OnServerEvent:Connect(function(player: Player) -- whatever else the device sends is not even looked at
	local saved = saves:get(player.UserId)
	if not saved or tooFast(player) then
		return
	end
	saved.coins += live:get("coins.press")
	saves:touch(player.UserId)
	player:SetAttribute("Coins", saved.coins)
end)

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do -- who was here before this script
	task.spawn(join, player)
end
Players.PlayerRemoving:Connect(function(player: Player)
	window[player] = nil
	saves:leave(player.UserId)
end)
game:BindToClose(function()
	saves:close()
end)

while true do -- once a minute
	live:refresh()
	task.wait(60)
	saves:writeAll()
end
