-- lune run test     from this folder: builds the place and plays it, without Studio.
local fs = require("@lune/fs")
local process = require("@lune/process")
local T = require("../tests/harness")
local Roblox = require("../tests/roblox")

if not fs.isDir("build") then
	fs.writeDir("build")
end
local built = process.exec("rojo", { "build", "-o", "build/place.rbxl" })
if not built.ok then
	print(built.stderr)
	process.exit(1)
end

local function open(live: boolean?): any
	local world = Roblox.open("build/place.rbxl")
	world.studio = not live
	return world
end
local function come(world: any): (any, any, any) -- the player, their button, the number they see
	local player = world.join("Ana", 1)
	world.step(1)
	local view = player.PlayerGui.Main.View
	return player, view.Body.Press, view.Header.Right.Counter.Value
end

T.it("a press gives a coin, and the counter shows it", function()
	local world = open()
	world.start()
	local player, button, counter = come(world)
	T.eq(button.Face.Label.Text, "Press me")
	T.eq(counter.Text, "0")
	world.press(button)
	world.step(1)
	T.eq(player:GetAttribute("Coins"), 1)
	T.eq(counter.Text, "1")
	T.eq(world.errors[1], nil)
end)
T.it("a device that says 1000 presses in a second, or how many coins it wants, gets no more than a finger", function()
	local world = open()
	world.start()
	local player = come(world)
	world.spawn("client", function()
		for _ = 1, 1000 do
			world.game:GetService("ReplicatedStorage").Press:FireServer(1e9)
		end
	end)
	world.step(1)
	T.eq(player:GetAttribute("Coins"), 12)
end)
T.it("who leaves and comes back has their coins: in Studio, and with the real store", function()
	for _, live in { false, true } do
		local world = open(live)
		world.start()
		local player, button = come(world)
		world.press(button)
		world.step(1)
		world.leave(player)
		world.step(5)
		player, button = come(world)
		T.eq(player:GetAttribute("Coins"), 1)
		world.close()
		T.eq(world.stores.Saves ~= nil, live, "only a live server may touch the real store.")
		T.eq(world.errors[1], nil)
	end
end)
T.it("during an outage the button waits, and no coins get lost", function()
	local world = open(true)
	world.start()
	world.stores.Saves.player_1 = '{"v":1,"coins":40}'
	world.down = true
	local player, button = come(world)
	world.press(button)
	T.eq(button.Face.Label.Text, "Loading")
	world.down = false
	world.step(60)
	T.eq(button.Face.Label.Text, "Press me")
	T.eq(player:GetAttribute("Coins"), 40)
end)
T.it("a save from a newer version is left alone, and the player is told", function()
	local world = open(true)
	world.start()
	local newer = '{"v":9,"coins":40}'
	world.stores.Saves.player_1 = newer
	local player, button = come(world)
	world.press(button)
	T.ok(player.PlayerGui.Main.View:FindFirstChild("Popup"), "no popup")
	world.close()
	T.eq(world.stores.Saves.player_1, newer)
end)
T.it("a live number changes the game within a minute", function()
	local world = open()
	world.start()
	local player, button = come(world)
	world.configs["coins.press"] = 5
	world.step(61)
	world.press(button)
	world.step(1)
	T.eq(player:GetAttribute("Coins"), 5)
end)
process.exit(if T.finish() > 0 then 1 else 0)
