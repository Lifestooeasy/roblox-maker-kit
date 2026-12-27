local T = require("../tests/harness")
local Roblox = require("../tests/roblox")
local rbx = require("@lune/roblox")
local fs = require("@lune/fs")
local Fit = require("./src/Fit")
local Letters = require("./src/Letters")

-- phone upright, phones on their side, tablet, laptop, large screen
local SCREENS = { { 390, 844 }, { 667, 375 }, { 844, 390 }, { 1024, 768 }, { 1366, 768 }, { 2560, 1440 } }

local function open(size: any): (any, any)
	local world = Roblox.new()
	world.screen = rbx.Vector2.new(size[1], size[2])
	world.modules("ui-kit/src").Name = "kit"
	local holder = rbx.Instance.new("Folder")
	holder.Name, holder.Parent = "StarterPlayerScripts", world.game:GetService("StarterPlayer")
	local script = rbx.Instance.new("LocalScript")
	script.Name, script.Source, script.Parent = "Example", fs.readFile("ui-kit/example.luau"), holder
	local player = world.join("Ana", 1)
	return world, player.PlayerGui
end

T.it("the example runs on every screen, and every property in it exists", function()
	for _, size in SCREENS do
		local world, gui = open(size)
		T.eq(world.errors[1], nil)
		T.ok(gui.Main.View.Body:FindFirstChild("Shop"))
		T.eq(gui.Main.View.Header.Right.Counter.Value.Text, "1,234")
	end
end)
T.it("a tap opens the popup, its X closes it", function()
	local world, gui = open(SCREENS[3])
	world.press(gui.Main.View.Body.Shop)
	world.step(1)
	local popup = gui.Main.View:FindFirstChild("Popup")
	T.ok(popup, "no popup")
	world.press(popup.Card.Head.Close)
	world.step(1)
	T.eq(gui.Main.View:FindFirstChild("Popup"), nil)
	T.eq(world.errors[1], nil)
end)
T.it("turning the phone lays it out again", function()
	local world, gui = open({ 844, 390 })
	T.eq(gui.Main.View.Size.X.Offset, 844)
	world.screen = rbx.Vector2.new(390, 844)
	world.step(1)
	T.eq(gui.Main.View.Size.X.Offset, 390)
end)
T.it("nothing shrinks on a phone, and nothing gets huge on a large screen", function()
	for _, size in SCREENS do
		local s = Fit.scale(size[1], size[2])
		T.ok(s >= 1 and s <= 1.6)
	end
	T.eq(Fit.scale(844, 390), 1)
	T.eq(Fit.scale(2560, 1440), 1.6)
	T.eq(Fit.columns(300, 64, 8), 4)
	T.eq(Fit.columns(20, 64, 8), 1)
end)
T.it("words fit, numbers are short", function()
	for _, word in { "Go", "Shop", "Settings", "Leaderboard" } do
		local size = Letters.fit(word, 62, 18)
		T.ok(size <= 18 and (Letters.wide(word) + 0.26) * size <= 62, word)
	end
	for value, text in { [0] = "0", [999] = "999", [1234] = "1,234", [12480] = "12.4K", [999999] = "999K", [2e6] = "2M", [1.55e9] = "1.5B" } do
		T.eq(Letters.short(value), text)
	end
end)
T.it("a misspelled property is found", function()
	local world = Roblox.new()
	local Make = world.require(world.modules("ui-kit/src").Make)
	T.breaks(function()
		Make.make("Frame", { Sise = 1 })
	end)
end)
return T.finish
