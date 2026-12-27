-- The promise of Shop.luau: a purchase is given once, and never lost. Tried with outages, repeats, two servers at once, and mistakes in the list.
local T = require("../tests/harness")
local More = require("./more-roblox")
local Saves = require("../saves/src/Saves")
local MemoryStore = require("../saves/src/MemoryStore")

local SHAPE = { blank = function(): { [string]: any }
	return { coins = 0 }
end, steps = {} }

local world: any, get: any
-- One server with a shop. The store of the saves and the ledger can be shared by two of them.
local function server(store: any, ledger: any, products: any?): any
	local task = world.globals.task
	local saves = Saves.new({ store = store, shape = SHAPE, wait = task.wait, spawn = task.spawn, log = function() end })
	local thanked = {}
	local shop = get("server/Shop").new({
		products = products or { coins100 = { id = 11, give = function(saved: any)
			saved.coins += 100
		end } },
		saves = saves, ledger = ledger, wait = task.wait, spawn = task.spawn,
		given = function(_, what)
			table.insert(thanked, what)
		end,
	})
	local s = { saves = saves, shop = shop, thanked = thanked }
	function s.come()
		world.spawn("server", function()
			saves:join(1)
			shop.joined(1)
		end)
		world.step(1)
	end
	function s.report(id: string, product: number?): boolean
		local answer = false
		world.spawn("server", function()
			answer = shop.receipt({ PlayerId = 1, ProductId = product or 11, PurchaseId = id })
		end)
		world.step(1)
		return answer
	end
	function s.coins(): number?
		local saved = saves:get(1)
		return saved and saved.coins
	end
	function s.leave()
		saves:leave(1)
		world.step(60)
	end
	return s
end
local function fresh(): (any, any)
	world, get = More.bare()
	return MemoryStore.new(), world.game:GetService("DataStoreService"):GetDataStore("Purchases")
end

T.it("a purchase is given and kept; the same one reported again gives nothing", function()
	local store, ledger = fresh()
	local one = server(store, ledger)
	one.come()
	T.ok(one.report("p1"))
	T.ok(one.report("p1"), "done is done, also the second time")
	T.eq(one.coins(), 100)
	T.eq(#one.thanked, 1)
	T.ok(one.report("p2"), "another purchase of the same thing")
	T.eq(one.coins(), 200)
	T.eq(store.kept.player_1.coins, 200, "written at once")
	one.leave()
	local two = server(store, ledger)
	two.come()
	T.ok(two.report("p1"), "reported again on another server")
	T.eq(two.coins(), 200)
end)

T.it("no data store: nothing is given and Roblox is told to ask again", function()
	local store, ledger = fresh()
	local one = server(store, ledger)
	one.come()
	world.down = true
	T.ok(not one.report("p1"))
	T.eq(one.coins(), 0)
	world.down = false
	T.ok(one.report("p1"))
	T.eq(one.coins(), 100)
end)

T.it("bought while the save is still loading: given as soon as it is there", function()
	local store, ledger = fresh()
	local one = server(store, ledger)
	store.down = true
	one.come()
	T.ok(one.report("p1"))
	T.eq(one.coins(), nil)
	store.down = false
	world.step(60)
	T.eq(one.coins(), 100)
end)

T.it("the server dies before the save is written: the next visit gives it", function()
	local store, ledger = fresh()
	local one = server(store, ledger)
	one.come()
	store.down = true -- the purchase list works, the saves do not
	T.ok(one.report("p1"))
	T.eq(store.kept.player_1, nil)
	store.down = false
	local two = server(store, ledger) -- the first server is gone, without a goodbye
	two.come()
	T.eq(two.coins(), 100)
end)

T.it("two servers at once, and an old save written over the new one: once, and not lost", function()
	local store, ledger = fresh()
	local one, two = server(store, ledger), server(store, ledger)
	one.come()
	two.come() -- the player is already on the next server, with the save from before the purchase
	T.ok(one.report("p1"))
	T.eq(store.kept.player_1.coins, 100)
	two.saves:get(1).coins += 5
	two.saves:touch(1)
	two.leave()
	T.eq(store.kept.player_1.coins, 5, "the purchase is gone from the save ...")
	local three = server(store, ledger)
	three.come()
	T.eq(three.coins(), 105, "... and comes back")
	three.leave()
	local four = server(store, ledger)
	four.come()
	T.eq(four.coins(), 105)
end)

T.it("a product that is not in the list, or cannot be given, is never called done and lost", function()
	local store, ledger = fresh()
	local works = false
	local list = { hat = { id = 12, give = function(saved: any)
		assert(works, "broken")
		saved.hat = true
	end } }
	local one = server(store, ledger, list)
	one.come()
	T.ok(not one.report("p1", 99), "unknown: Roblox asks again")
	T.ok(one.report("p2", 12), "written down, but it could not be given")
	T.eq(one.saves:get(1).hat, nil)
	T.ok(string.find(world.said[2], "could not be given"), world.said[2])
	one.leave()
	works = true
	local two = server(store, ledger, list)
	two.come()
	T.eq(two.saves:get(1).hat, true)
end)

T.it("two products with one id are a mistake that is found at the start; 0 may be there twice", function()
	local store, ledger = fresh()
	local function give() end
	server(store, ledger, { a = { id = 0, give = give }, b = { id = 0, give = give } })
	T.ok(string.find(T.breaks(function()
		server(store, ledger, { a = { id = 5, give = give }, b = { id = 5, give = give } })
	end), "two products"))
end)
return T.finish
