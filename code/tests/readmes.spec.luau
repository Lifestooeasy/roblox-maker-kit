-- The example in the README of a brick is the first thing somebody copies: so it has to run. Takes the first lua block of each and starts it.
local fs = require("@lune/fs")
local rbx = require("@lune/roblox")
local T = require("./harness")
local Roblox = require("./roblox")

local function run(brick: string, folder: string, side: string): any
	local text = string.match(fs.readFile(brick .. "/README.md"), "```lua\n(.-)\n```")
	assert(text, "there is no lua block")
	local world = Roblox.new()
	world.globals.print = function() end
	local game = world.game
	game:GetService("Players")
	local modules = world.modules(brick .. "/src")
	modules.Name = folder
	local script = rbx.Instance.new(if side == "client" then "LocalScript" else "Script")
	script.Name, script.Source = "Example", text
	if side == "client" then
		local holder = rbx.Instance.new("Folder")
		holder.Name, holder.Parent = "StarterPlayerScripts", game:GetService("StarterPlayer")
		script.Parent = holder
	else
		script.Parent = game:GetService("ServerScriptService")
		if folder ~= "draws" then
			modules.Parent = script.Parent
		end
		world.start()
	end
	world.player = world.join("Ana", 1)
	world.step(2)
	T.eq(world.errors[1], nil)
	return world
end

T.it("ui-kit", function()
	local world = run("ui-kit", "kit", "client")
	local view = world.player.PlayerGui.Main.View
	world.press(view.Body.Play)
	T.eq(view.Header.Right.Counter.Value.Text, "1,234")
	T.ok(view:FindFirstChild("Popup"))
end)
T.it("shapes", function()
	local world = run("shapes", "shapes", "client")
	T.eq(world.game:GetService("Workspace").Tree.ClassName, "MeshPart")
end)
T.it("saves", function()
	local world = run("saves", "saves", "server")
	world.close()
	T.eq(world.errors[1], nil)
end)
T.it("live-numbers", function()
	run("live-numbers", "live", "server")
end)
T.it("random-draws", function()
	run("random-draws", "draws", "server")
end)
return T.finish
