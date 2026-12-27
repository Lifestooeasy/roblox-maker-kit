--!strict
-- Main.client.luau: the device's side of the small game. It shows, plays and asks; it adds up nothing by itself.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local get = require :: any -- the parts arrive one after the other: each is waited for
local kitFolder, shared, client = ReplicatedStorage:WaitForChild("kit"), ReplicatedStorage:WaitForChild("shared"), script.Parent:WaitForChild("client")
local function part(name: string): any
	return get(client:WaitForChild(name))
end
local Kit, Theme, Letters = get(kitFolder:WaitForChild("Kit")), get(kitFolder:WaitForChild("Theme")), get(kitFolder:WaitForChild("Letters"))
local Settings = get(shared:WaitForChild("Settings"))
local calls = get(ReplicatedStorage:WaitForChild("CallList"))
local Arrow, CodeBox, HideOthers, Invite, LowDetail, TopPage = part("Arrow"), part("CodeBox"), part("HideOthers"), part("Invite"), part("LowDetail"), part("TopPage")
local player = Players.LocalPlayer
local COINS100 = 0 -- the id of the product, the same as in Goods.luau

local kit = Kit.new(Theme.Day)
local screen = kit:screen({ name = "Main", title = "My game", page = false, parent = player:WaitForChild("PlayerGui") })
local messages = part("Messages").new(kit, screen)
local sounds = part("Sounds").new({ tap = { asset = "" }, good = { asset = "" } }) -- "rbxassetid://" and a number
sounds.music("")

local settings = part("SettingsPage").new({
	kit = kit, screen = screen, settings = Settings, player = player,
	change = function(key: string, value: any, byHand: boolean)
		if key == "music" or key == "sounds" then
			sounds.volume(key, value)
		elseif key == "lowDetail" then
			LowDetail.set(value)
		elseif key == "hideOthers" then
			HideOthers.set(value)
		end
		if byHand then
			calls.setting.send(key, value)
		end
	end,
})
part("Keys").on("Settings", { Enum.KeyCode.P }, settings.open)

calls.toast.on(function(text: string, hue: string?)
	messages.toast(text, hue)
	if hue == "good" then
		sounds.play("good")
	end
end)
calls.list.on(function(which: string, list: any)
	TopPage.open(kit, screen, if which == "friends" then "Friends" else "Top 10", list, Letters.short)
end)

local function buy()
	if COINS100 == 0 then
		messages.toast("Not on sale yet")
	else
		MarketplaceService:PromptProductPurchase(player, COINS100) -- Roblox asks "are you sure?" itself
	end
end
local BUTTONS = {
	{ "Press", "good", calls.press.send },
	{ "Daily", "gold", calls.daily.send },
	{ "Gift", "gold", calls.playtime.send },
	{ "Code", "main", function()
		CodeBox.open(kit, screen, calls.code.send)
	end },
	{ "Top", "main", function()
		calls.top.send("global")
	end },
	{ "Friends", "main", function()
		calls.top.send("friends")
	end },
	{ "Invite", "main", function()
		if not Invite.open("Come and play with me!") then
			messages.toast("Not possible here")
		end
	end },
	{ "Group", "main", calls.group.send },
	{ "Shop", "good", buy },
	{ "Settings", "quiet", settings.open },
} :: { { any } }
local grid = Instance.new("Frame")
grid.Name, grid.BackgroundTransparency, grid.Size, grid.Parent = "Buttons", 1, UDim2.fromScale(0.5, 1), screen.body
local layout = Instance.new("UIGridLayout")
layout.CellSize, layout.CellPadding, layout.SortOrder, layout.Parent = UDim2.fromOffset(104, 48), UDim2.fromOffset(8, 8), Enum.SortOrder.LayoutOrder, grid
for i, row in BUTTONS do
	local button = kit:button({ name = row[1], text = row[1], hue = row[2], size = UDim2.fromOffset(104, 48), parent = grid, onTap = function()
		sounds.play("tap")
		row[3]()
	end })
	button.root.LayoutOrder = i
end

Arrow.to(Workspace:WaitForChild("Goal"), "Go here", function()
	messages.toast("You found it", "good")
end)
