local T = require("../tests/harness")
local Versions = require("./src/Versions")
local Saves = require("./src/Saves")
local MemoryStore = require("./src/MemoryStore")
local Roblox = require("../tests/roblox")

-- Three versions: 1 { gold }, 2 { coins }, 3 { coins, items }
local SHAPE = {
	blank = function(): { [string]: any }
		return { coins = 0, items = {} }
	end,
	steps = {
		function(saved: any)
			saved.coins, saved.gold = saved.gold, nil
		end,
		function(saved: any)
			saved.items = {}
		end,
	},
	problem = function(saved: any): string?
		return if type(saved.coins) == "number" and saved.coins >= 0 then nil else "coins are wrong"
	end,
}
-- its own clock, so that nothing here takes time
local function fresh()
	local world, store, said = Roblox.new(), MemoryStore.new(), {}
	local task = world.globals.task
	local saves = Saves.new({ store = store, shape = SHAPE, wait = task.wait, spawn = task.spawn, log = function(line)
		table.insert(said, line)
	end })
	return saves, store, world, said
end
local function join(saves, world, id)
	world.spawn("server", function()
		saves:join(id)
	end)
	world.step()
end

T.it("a save of every old version opens", function()
	for _, old in { { v = 1, gold = 5 }, { v = 2, coins = 5 }, { v = 3, coins = 5, items = {} } } :: { any } do
		local saved = Versions.open(SHAPE, old)
		T.eq(saved.v, 3)
		T.eq(saved.coins, 5)
		T.eq(#saved.items, 0)
	end
end)
T.it("a new player gets a blank one, in today's version", function()
	T.eq(Versions.open(SHAPE, nil).v, 3)
end)
T.it("what is broken or too new does not open, and stays as it was", function()
	for _, bad in { "text", {}, { v = 4, coins = 1 }, { v = 1 }, { v = 3, coins = -1, items = {} } } :: { any } do
		local saved, why = Versions.open(SHAPE, bad)
		T.eq(saved, nil)
		T.ok(why)
	end
	local saves, store, world = fresh()
	local newer = { v = 9, coins = 1 }
	store.kept.player_1 = newer
	join(saves, world, 1)
	T.eq(saves:state(1), "refused")
	saves:touch(1)
	saves:leave(1)
	world.step(60)
	T.eq(store.kept.player_1, newer)
end)
T.it("joining, changing, leaving, coming back", function()
	local saves, store, world = fresh()
	join(saves, world, 1)
	saves:get(1).coins = 12
	saves:touch(1)
	saves:leave(1)
	world.step(1)
	T.eq(store.kept.player_1.coins, 12)
	join(saves, world, 1)
	T.eq(saves:get(1).coins, 12)
end)
T.it("an outage while loading never makes an empty save", function()
	local saves, store, world = fresh()
	store.kept.player_1 = { v = 3, coins = 99, items = {} }
	store.down = true
	join(saves, world, 1)
	T.eq(saves:state(1), "loading")
	T.eq(saves:get(1), nil)
	world.step(20)
	store.down = false
	world.step(40)
	T.eq(saves:get(1).coins, 99)
end)
T.it("an outage while leaving: the last write is tried again, and who comes back waits for it", function()
	local saves, store, world = fresh()
	join(saves, world, 1)
	saves:get(1).coins = 7
	saves:touch(1)
	store.down = true
	saves:leave(1)
	join(saves, world, 1)
	world.step(2)
	T.eq(saves:state(1), "loading")
	store.down = false
	world.step(10)
	T.eq(saves:get(1).coins, 7)
end)
T.it("a save with a problem is not written", function()
	local saves, store, world, said = fresh()
	store.kept.player_1 = { v = 3, coins = 4, items = {} }
	join(saves, world, 1)
	saves:get(1).coins = -5
	saves:touch(1)
	saves:writeAll()
	T.eq(store.kept.player_1.coins, 4)
	T.eq(#said, 1)
end)
T.it("the memory store refuses what a data store cannot keep", function()
	local store = MemoryStore.new()
	for _, bad in { { a = 0 / 0 }, { a = print }, { 1, a = 2 }, { [1] = 1, [3] = 3 } } :: { any } do
		T.breaks(function()
			store.write("x", bad)
		end)
	end
end)
T.it("the Roblox store writes, reads, and never writes over a newer version", function()
	local world = Roblox.new()
	local folder = world.modules("saves/src")
	world.spawn("server", function()
		local store = world.require(folder.RobloxStore).new("Test")
		store.write("a", { v = 2, coins = 3 })
		T.eq(store.read("a").coins, 3)
		T.breaks(function()
			store.write("a", { v = 1, coins = 0 })
		end)
		T.eq(store.read("a").coins, 3)
		T.eq(store.read("nobody"), nil)
		world.down = true
		T.breaks(function()
			store.read("a")
		end)
		world.done = true
	end)
	world.step(5)
	T.eq(world.errors[1], nil)
	T.ok(world.done, "it did not get to the end")
end)
return T.finish
