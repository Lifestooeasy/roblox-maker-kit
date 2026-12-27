-- A LocalScript, in StarterPlayerScripts. The kit lies in ReplicatedStorage as a folder "kit".
local kitFolder = game:GetService("ReplicatedStorage"):WaitForChild("kit")
local Kit = require(kitFolder:WaitForChild("Kit"))
local Theme = require(kitFolder:WaitForChild("Theme"))
local kit = Kit.new(Theme.Day)

local screen = kit:screen({ name = "Main", title = "My game", parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") })
local coins = kit:counter({ value = 0, parent = screen.right })
local shop = kit:tile({ word = "Shop", sign = "🛒", hue = "gold", parent = screen.body, onTap = function()
	screen.popup("Shop", { kit:text("body", "Nothing here yet.") })
end })
shop.badge(1)
coins.set(1234)
