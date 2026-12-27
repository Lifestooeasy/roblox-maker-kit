-- lune run saves/example
local task = require("@lune/task")
local Saves = require("./src/Saves")
local MemoryStore = require("./src/MemoryStore")

local shape = {
	blank = function()
		return { coins = 0, items = {} }
	end,
	steps = { function(saved) -- version 1 had no items
		saved.items = {}
	end },
}
local store = MemoryStore.new()
store.kept.player_7 = { v = 1, coins = 40 } -- somebody who has not been here for a long time
local saves = Saves.new({ store = store, shape = shape, wait = task.wait, spawn = task.spawn })

local saved = saves:join(7)
saved.coins += 5
saves:touch(7)
saves:leave(7)
print(store.kept.player_7) --> { v = 2, coins = 45, items = {} }
