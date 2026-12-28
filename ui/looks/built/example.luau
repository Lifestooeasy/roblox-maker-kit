-- A LocalScript, in StarterPlayerScripts. The folder src lies in ReplicatedStorage as "looks".
local looks = game:GetService("ReplicatedStorage"):WaitForChild("looks")
local Pow = require(looks:WaitForChild("Pow"))
local Neon = require(looks:WaitForChild("Neon"))

local gui = Instance.new("ScreenGui")
gui.Name, gui.ResetOnSpawn, gui.ZIndexBehavior = "Looks", false, Enum.ZIndexBehavior.Sibling
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")

local function half(name: string, x: number, colour: string): Frame
	local f = Instance.new("Frame")
	f.Name, f.Size, f.Position, f.BorderSizePixel = name, UDim2.fromScale(0.5, 1), UDim2.fromScale(x, 0), 0
	f.BackgroundColor3, f.Parent = Color3.fromHex(colour), gui
	return f
end
local function at(x: number, y: number): UDim2
	return UDim2.fromOffset(x, y)
end

local pow = half("Comic", 0, "8D63E6")
Pow.bubble(pow, { position = at(16, 60), text = "Open a crate" })
Pow.star(pow, { position = at(210, 40), side = 90, text = "1st!" })
local _, shop = Pow.tile(pow, { position = at(16, 130), text = "Shop", sign = "🛒", hue = Pow.HUE.orange })
shop.badge(2)
Pow.tile(pow, { position = at(86, 130), text = "Bag", sign = "🎒", hue = Pow.HUE.pink })
Pow.card(pow, { position = at(170, 140), size = UDim2.fromOffset(100, 130), text = "Clogs" })
local _, eggs = Pow.tab(pow, { position = at(16, 204), text = "Eggs" })
eggs.open(true)
Pow.tab(pow, { position = at(16, 244), text = "Pets" })
local _, progress = Pow.bar(pow, { position = at(16, 288), size = UDim2.fromOffset(250, 18) })
progress.to(0.6)
Pow.button(pow, { position = at(16, 318), text = "Race" })
Pow.button(pow, { position = at(156, 318), text = "Back", hue = Pow.HUE.pale })

local neon = half("Night", 0.5, "1A1046")
local window = Neon.frame(neon, { name = "Window", position = at(20, 60), size = UDim2.fromOffset(270, 250), board = "window", round = 24, halo = true })
local _, odds = Neon.tab(window, { position = at(16, 16), text = "Odds", tube = "pink" })
odds.open(true)
Neon.tab(window, { position = at(114, 16), text = "Book", tube = "violet" })
Neon.frame(window, { name = "Card", position = at(16, 68), size = UDim2.fromOffset(238, 60), board = "card", tube = "blue" })
local _, goal = Neon.bar(window, { position = at(16, 148), size = UDim2.fromOffset(238, 12) })
goal.to(0.66)
Neon.button(window, { position = at(16, 182), size = UDim2.fromOffset(110, 48), text = "Buy", board = "go", tube = "green" })
Neon.button(window, { position = at(144, 182), size = UDim2.fromOffset(110, 48), text = "Close", board = "stop", tube = "red" })
