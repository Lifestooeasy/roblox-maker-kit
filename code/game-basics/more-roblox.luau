-- more-roblox.luau: what the stand-in in ../tests does not have and these bricks need: shop, badges, friends, ordered lists, sounds, a restart.
--   local world = More.open()                     the demo place, played like any other world of the stand-in
--   local world, get = More.bare()                an empty one;  get("server/Badges")  gives a module of this folder
-- What the tests can turn:   world.owns[passId], world.badge[id], world.member, world.friends = { ids }, world.product(id, purchaseId), world.said (warnings)
local fs = require("@lune/fs")
local process = require("@lune/process")
local rbx = require("@lune/roblox")
local Roblox = require("../tests/roblox")

local More = {}
local w: any = nil

local function signal(): any
	local list = {}
	return {
		Connect = function(_, fn)
			local link = { fn = fn, side = w.side, Connected = true }
			function link.Disconnect()
				link.Connected = false
			end
			table.insert(list, link)
			return link
		end,
		fire = function(...)
			for _, link in table.clone(list) do
				if link.Connected then
					w.spawn(link.side, link.fn, ...)
				end
			end
		end,
	}
end
function More.signal(object: any, name: string): any
	local mine = w.more[object] or {}
	w.more[object] = mine
	mine[name] = mine[name] or signal()
	return mine[name]
end
for class, names in {
	MarketplaceService = { "PromptGamePassPurchaseFinished" }, DataModel = { "ServerRestartScheduled" }, InputAction = { "Pressed" },
	TextChatCommand = { "Triggered" }, Player = { "CharacterAdded" }, Instance = { "DescendantAdded" },
} do
	for _, name in names do
		rbx.implementProperty(class, name, function(object)
			return More.signal(object, name)
		end)
	end
end
local function method(class: string, name: string, fn: (...any) -> ...any)
	rbx.implementMethod(class, name, fn)
end
local function ask() -- every question to Roblox takes a moment, and can fail
	w.globals.task.wait(0.1)
	if w.down then
		error("502: Roblox does not answer", 0)
	end
end

method("MarketplaceService", "BindReceiptHandler", function(_, kind, fn)
	assert(kind == rbx.Enum.ReceiptType.DeveloperProduct and not w.receipts, "one handler for each kind")
	w.receipts = fn
end)
method("MarketplaceService", "UserOwnsGamePassAsync", function(_, _userId, id)
	ask()
	return w.owns[id] == true
end)
method("MarketplaceService", "PromptProductPurchase", function(_, _player, id)
	table.insert(w.prompts, id)
end)
method("BadgeService", "GetBadgeInfoAsync", function(_, id)
	ask()
	return { IsEnabled = w.badge[id] ~= "off" }
end)
method("BadgeService", "UserHasBadgeAsync", function(_, _userId, id)
	ask()
	return w.badge[id] == "has"
end)
method("BadgeService", "AwardBadgeAsync", function(_, _userId, id)
	ask()
	table.insert(w.awarded, id)
	w.badge[id] = "has"
	return true
end)
method("Player", "IsInGroupAsync", function()
	ask()
	return w.member
end)
method("Player", "IsFriendsWithAsync", function(_, id)
	ask()
	return table.find(w.friends, id) ~= nil
end)
method("Player", "GetFriendsWhoPlayedAsync", function()
	ask()
	return table.clone(w.friends)
end)
method("GroupService", "GetGroupInfoAsync", function()
	ask()
	return { Owner = { Id = w.groupOwner } }
end)
method("UserService", "GetUserInfosByUserIdsAsync", function(_, ids)
	ask()
	local out = {}
	for i = #ids, 1, -1 do -- not in the order asked, as in Roblox; and id 404 does not exist
		if ids[i] ~= 404 then
			table.insert(out, { Id = ids[i], Username = "user" .. ids[i], DisplayName = "Name" .. ids[i] })
		end
	end
	return out
end)
method("SocialService", "CanSendGameInviteAsync", function()
	ask()
	return w.mayInvite
end)
method("SocialService", "PromptGameInvite", function(_, _player, options)
	table.insert(w.prompts, options.PromptMessage)
end)
method("TextService", "FilterStringAsync", function(_, text)
	ask()
	return { GetNonChatStringForBroadcastAsync = function()
		return (string.gsub(text, "rude", "####"))
	end }
end)
method("UserInputService", "GetFocusedTextBox", function()
	return w.typing
end)
method("ReplicatedFirst", "RemoveDefaultLoadingScreen", function()
	w.ownScreen = true
end)
method("DataModel", "IsLoaded", function()
	return w.arrived
end)
method("AudioPlayer", "Play", function(audio)
	table.insert(w.played, audio.Name)
end)

-- An ordered store: whole numbers only, 100 keys at once, best first.
method("DataStoreService", "GetOrderedDataStore", function(_, name)
	local kept = w.ordered[name] or {}
	w.ordered[name] = kept
	local store = {}
	function store.SetAsync(_, key, value)
		ask()
		assert(type(key) == "string" and type(value) == "number" and value % 1 == 0, "103: only whole numbers")
		kept[key] = value
	end
	function store.GetSortedAsync(_, up, size)
		ask()
		assert(size >= 1 and size <= 100, "page size")
		local rows = {}
		for key, value in kept do
			table.insert(rows, { key = key, value = value })
		end
		table.sort(rows, function(a, b)
			return if up then a.value < b.value else a.value > b.value
		end)
		return { GetCurrentPage = function()
			return table.move(rows, 1, size, 1, {})
		end }
	end
	function store.BatchGetAsync(_, keys)
		ask()
		assert(#keys >= 1 and #keys <= 100, "too many keys")
		local out = {}
		for _, key in keys do
			if kept[key] then
				out[key] = { value = kept[key] }
			end
		end
		return out
	end
	return store
end)

local function dress(world: any): any
	w = world
	for key, value in {
		more = {}, owns = {}, badge = {}, awarded = {}, prompts = {}, played = {}, friends = {}, ordered = {}, said = {}, member = false, mayInvite = true, arrived = true,
	} :: any do
		world[key] = value
	end
	world.globals.warn = function(...)
		table.insert(world.said, table.concat({ ... }, " "))
	end
	world.globals.print = function() end
	-- Roblox reports a purchase. Returns the word of the handler: "Processed" or "NotProcessedYet"
	function world.product(id: number, purchaseId: string): string
		local answer: any
		world.spawn("server", function()
			answer = world.receipts({ PlayerId = if world.player then world.player.UserId else 1, ProductId = id, PurchaseId = purchaseId, CurrencySpent = 1 })
		end)
		world.step(1)
		return if answer then answer.Name else "no answer"
	end
	return world
end

function More.bare(): (any, (path: string) -> any)
	local world = dress(Roblox.new())
	for _, folder in { "shared", "server", "client" } do
		world.modules("game-basics/src/" .. folder)
	end
	world.modules("ui-kit/src").Name = "kit"
	return world, function(path)
		local folder, name = string.match(path, "(%w+)/(%w+)")
		local side = if folder == "server" then "server" else "client"
		return world.require(world.game:GetService("ReplicatedStorage")[folder][name], side)
	end
end

local built = false
-- change: goods(text) -> text, to give ids to products and passes; the demo itself has none
function More.open(change: ((source: string) -> string)?): any
	if not built then
		if not fs.isDir("build") then
			fs.writeDir("build")
		end
		local made = process.exec("rojo", { "build", "game-basics/demo.project.json", "-o", "build/game-basics-test.rbxl" })
		assert(made.ok, made.stderr)
		built = true
	end
	local world = dress(Roblox.open("build/game-basics-test.rbxl"))
	local goods = world.game:GetService("ServerScriptService").Goods
	goods.Source = if change then change(goods.Source) else goods.Source
	return world
end

return More
