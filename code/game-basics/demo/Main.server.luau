--!strict
-- Main.server.luau: all bricks of this folder in one small game. Take out what you need. The server owns the coins; a device only says what was tapped.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local server = ServerScriptService.server
local Letters = require(ReplicatedStorage.kit.Letters)
local Settings = require(ReplicatedStorage.shared.Settings)
local calls: any = require(ReplicatedStorage.CallList)
local Saves = require(ServerScriptService.saves.Saves)
local MemoryStore = require(ServerScriptService.saves.MemoryStore)
local RobloxStore = require(ServerScriptService.saves.RobloxStore)
local Goods = require(ServerScriptService.Goods)

local testing = RunService:IsStudio() -- Studio forgets everything, and can break nothing
local saves = Saves.new({
	store = if testing then MemoryStore.new() else RobloxStore.new("Saves"),
	shape = { blank = function(): { [string]: any }
		return { coins = 0 }
	end, steps = {} },
	wait = task.wait,
	spawn = task.spawn,
})
local suffix = if testing then "Test" else "" -- in Studio the other lists go into stores of their own

local board = require(server.Leaderstats).new({ { name = "Coins", from = function(saved)
	return saved.coins
end, short = Letters.short } })
local shop = require(server.Shop).new({
	products = Goods.products, saves = saves, ledger = DataStoreService:GetDataStore("Purchases" .. suffix), wait = task.wait, spawn = task.spawn,
	given = function(userId, what)
		local player = Players:GetPlayerByUserId(userId)
		if player then
			board.show(player, saves:get(userId))
			calls.toast.to(player, `Thank you! {what}`, "good")
		end
	end,
})
local passes = require(server.Passes).new(Goods.passes)
local badges = require(server.Badges).new(Goods.badges)
local boost = require(server.FriendBoost).new(0.1, 0.3)
local top = require(server.TopLists).new(DataStoreService:GetOrderedDataStore("TopCoins" .. suffix))
local Daily = require(server.Daily)
local Group = require(server.Group)
local codes = require(server.Codes).new(Goods.codes)
local playtime = require(server.Playtime).new(Goods.playtime)

local function give(player: Player, saved: any, coins: number, why: string?)
	saved.coins += coins
	saves:touch(player.UserId)
	board.show(player, saved)
	top.put(player.UserId, saved.coins)
	if why then
		calls.toast.to(player, `{why}: +{coins}`, "good")
	end
end
-- Most calls need the save. Without one nothing happens.
local function on(name: string, fn: (player: Player, saved: any, ...any) -> ())
	calls[name].on(function(player: Player, ...: any)
		local saved = saves:get(player.UserId)
		if saved then
			fn(player, saved, ...)
		end
	end)
end

on("press", function(player, saved)
	give(player, saved, math.floor(10 * boost.of(player) * (if passes.has(player, "vip") then 2 else 1)))
	badges.give(player, "firstCoin")
end)
on("setting", function(player, saved, key, value)
	if Settings.put(saved, key, value) then
		saves:touch(player.UserId)
		Settings.show(player, saved)
	end
end)
on("daily", function(player, saved)
	local coins, streak = Daily.claim(saved, os.time(), Goods.daily)
	if coins then
		give(player, saved, coins, `Day {streak}`)
	else
		calls.toast.to(player, "Come back tomorrow")
	end
end)
on("playtime", function(player, saved)
	local coins = playtime.claim(saved, os.time())
	if coins then
		give(player, saved, coins, "Thanks for playing")
	else
		local wait = playtime.look(saved, os.time()).wait
		calls.toast.to(player, if wait then `In {math.ceil(wait / 60)} min` else "That was all for today")
	end
end)
on("code", function(player, saved, text)
	local coins, why = codes.redeem(saved, text, os.time())
	if coins then
		give(player, saved, coins, "Code")
	else
		calls.toast.to(player, if why == "used" then "You have had this one" elseif why == "over" then "This code is over" else "No such code", "danger")
	end
end)
on("group", function(player, saved)
	if Group.thank(player, saved, Goods.group) then
		give(player, saved, 500, "Member")
	else
		calls.toast.to(player, if saved.groupThanked then "You have had this one" else "Join the group, then rejoin")
	end
end)
on("top", function(player, _saved, which)
	calls.list.to(player, which, if which == "friends" then top.friends(player) else top.global())
end)

require(server.Life).start({
	saves = saves,
	ready = function(player, saved)
		Settings.show(player, saved)
		board.show(player, saved)
		top.put(player.UserId, saved.coins)
		task.spawn(boost.come, player)
		task.spawn(passes.look, player)
		task.spawn(shop.joined, player.UserId)
	end,
	leaving = function(player)
		boost.go(player)
		badges.forget(player)
		top.forget(player.UserId)
	end,
	minute = function()
		for _, player in Players:GetPlayers() do
			local saved = saves:get(player.UserId)
			if saved then
				playtime.tick(saved, 60, os.time())
				saves:touch(player.UserId)
			end
			task.spawn(passes.look, player)
		end
		top.write()
	end,
	tell = function(text)
		calls.toast.all(text)
	end,
})
shop.listen()
require(server.Admin).start({
	on = false, -- true while you test. On a live server only the owner can use them
	commands = { coins = function(player, words)
		local saved, coins = saves:get(player.UserId), tonumber(words[1])
		if saved and coins and coins == coins and coins >= 0 and coins < 1e12 then
			give(player, saved, math.floor(coins), "Admin")
		end
	end },
})
