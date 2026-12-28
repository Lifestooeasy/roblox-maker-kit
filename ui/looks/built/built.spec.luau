-- From the kit's top folder:  lune run ui/looks/built/test
local T = require("../../../code/tests/harness")
local Roblox = require("../../../code/tests/roblox")
local rbx = require("@lune/roblox")
local fs = require("@lune/fs")

local function open(): (any, any)
	local world = Roblox.new()
	world.screen = rbx.Vector2.new(667, 375)
	world.modules("ui/looks/built/src").Name = "looks"
	local holder = rbx.Instance.new("Folder")
	holder.Name, holder.Parent = "StarterPlayerScripts", world.game:GetService("StarterPlayer")
	local script = rbx.Instance.new("LocalScript")
	script.Name, script.Source, script.Parent = "Example", fs.readFile("ui/looks/built/example.luau"), holder
	local player = world.join("Ana", 1)
	return world, player.PlayerGui
end

T.it("the example runs, and every property in it exists", function()
	local world, gui = open()
	T.eq(world.errors[1], nil)
	T.ok(gui.Looks.Comic:FindFirstChild("Shop"))
	T.ok(gui.Looks.Night.Window:FindFirstChild("Buy"))
end)

T.it("a tile shows its number, a neon button has its tube", function()
	local _, gui = open()
	T.eq(gui.Looks.Comic.Shop.Badge.Visible, true)
	T.eq(gui.Looks.Night.Window.Buy.Edge:FindFirstChildOfClass("UIStroke").Thickness, 3)
end)

return T.finish
