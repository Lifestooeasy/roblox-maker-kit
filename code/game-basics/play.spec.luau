-- The demo place, played: from the loading screen to the end of the server.
local T = require("../tests/harness")
local More = require("./more-roblox")
local rbx = require("@lune/roblox")

local function sold(source: string): string -- the same goods, with ids
	local text = string.gsub(source, "id = 0", "id = 11")
	text = string.gsub(text, "vip = 0", "vip = 21")
	text = string.gsub(text, "firstCoin = 0", "firstCoin = 31")
	return (string.gsub(text, "group = 0", "group = 41"))
end
local function begin(change: any, before: ((world: any) -> ())?): any
	local world = More.open(change)
	if before then
		before(world)
	end
	world.start()
	local player = world.join("Ana", 1)
	world.step(2)
	local view = player.PlayerGui.Main.View
	local function tap(name: string)
		world.press(view.Body.Buttons[name])
		world.step(0.6)
	end
	local function toasts(): string
		local words = {}
		for _, card in view.Toasts:GetChildren() do
			if card.Name == "Toast" then
				table.insert(words, card.Text.Text)
			end
		end
		return table.concat(words, " | ")
	end
	local function send(name: string, ...: any)
		local values = { ... }
		world.spawn("client", function()
			world.game:GetService("ReplicatedStorage").Calls[name]:FireServer(table.unpack(values))
		end)
		world.step(0.3)
	end
	return { world = world, player = player, view = view, tap = tap, toasts = toasts, send = send, game = world.game }
end

T.it("every button of the demo can be tapped, without ids and without an error", function()
	local my = begin()
	for _, name in { "Press", "Daily", "Gift", "Code", "Top", "Friends", "Invite", "Group", "Shop", "Settings" } do
		my.tap(name)
		my.world.step(4)
		local popup = my.view:FindFirstChild("Popup")
		if popup then
			my.world.press(popup.Card.Head.Close)
		end
	end
	T.eq(my.world.errors[1], nil)
	T.eq(my.world.said[1], nil)
	T.eq(my.player.leaderstats.Coins.Value, "60", "10 for the press, 50 for the first day")
end)

T.it("the list at the top right: right name, short number, first column", function()
	local world, get = More.bare()
	local player: any = rbx.Instance.new("Player")
	local board = get("server/Leaderstats").new({
		{ name = "Coins", from = function(saved: any)
			return saved.coins
		end, short = function(n: number)
			return n // 1000 .. "K"
		end },
		{ name = "Wins", from = function(saved: any)
			return saved.wins
		end, first = true },
	})
	board.show(player, { coins = 12480, wins = 3.7 })
	board.show(player, { coins = 13000, wins = 4 })
	T.eq(#player:GetChildren(), 1)
	T.eq(player.leaderstats.Coins.Value, "13K")
	T.eq(player.leaderstats.Wins.ClassName, "IntValue")
	T.eq(player.leaderstats.Wins.Value, 4)
	T.eq(player.leaderstats.Wins.IsPrimary.Value, true)
	T.eq(world.errors[1], nil)
end)

T.it("calls: nonsense, floods and calls that do not exist never reach the game", function()
	local my = begin()
	my.send("press", 1e9, "give me all")
	T.eq(my.player.leaderstats.Coins.Value, "10")
	my.world.step(1)
	for _ = 1, 100 do
		my.world.spawn("client", function()
			my.game:GetService("ReplicatedStorage").Calls.press:FireServer()
		end)
	end
	my.world.step(0.3)
	T.eq(my.player.leaderstats.Coins.Value, "130", "12 in a second count")
	my.send("code", {})
	my.send("code", string.rep("A", 500))
	my.send("top", "worst")
	my.send("setting", "music", 5)
	my.send("setting", "coins", 5)
	my.send("setting")
	T.eq(my.player:GetAttribute("Set_music"), 0.5)
	T.eq(my.player:GetAttribute("Set_coins"), nil)
	T.ok(#my.world.said >= 3, "in Studio the output says what did not fit")
	T.eq(my.world.errors[1], nil)
end)

T.it("settings: the page shows them, a tap changes the sound at once, and they are still there on the next visit", function()
	local my = begin(nil, function(world)
		world.studio = false -- a live server, with the data store
	end)
	local fader = my.game:GetService("SoundService").music
	T.near(fader.Volume, 0.25, 0.001)
	my.tap("Settings")
	local card = my.view.Popup.Card
	T.eq(card.music.music.Face.Label.Text, "50%")
	my.world.press(card.music.music)
	my.world.press(card.hideOthers.hideOthers)
	T.eq(card.music.music.Face.Label.Text, "75%")
	T.near(fader.Volume, 0.75 ^ 2, 0.001)
	my.world.step(1)
	T.eq(my.player:GetAttribute("Set_music"), 0.75)
	my.world.leave(my.player)
	my.world.step(60)
	local again = my.world.join("Ana", 1)
	my.world.step(2)
	T.eq(again:GetAttribute("Set_music"), 0.75)
	T.eq(again:GetAttribute("Set_hideOthers"), true)
	T.eq(my.world.errors[1], nil)
end)

T.it("bought with Robux: coins, a thank-you, and never twice", function()
	local my = begin(sold)
	T.eq(my.world.product(11, "p1"), "Processed")
	T.eq(my.world.product(11, "p1"), "Processed")
	T.eq(my.player.leaderstats.Coins.Value, "100")
	T.eq(my.toasts(), "Thank you! coins100")
	T.eq(my.world.product(12, "p2"), "NotProcessedYet", "a product nobody knows")
	my.world.down = true
	T.eq(my.world.product(11, "p3"), "NotProcessedYet")
end)

T.it("a pass counts from the moment it is bought, and stays when Roblox does not answer", function()
	local my = begin(sold)
	T.eq(my.player:GetAttribute("Pass_vip"), false)
	my.world.owns[21] = true
	More.signal(my.game:GetService("MarketplaceService"), "PromptGamePassPurchaseFinished").fire(my.player, 21, true)
	my.world.step(1)
	my.tap("Press")
	T.eq(my.player.leaderstats.Coins.Value, "20")
	my.world.down = true
	my.world.step(120)
	T.eq(my.player:GetAttribute("Pass_vip"), true)
	my.world.down = false
	my.world.owns[21] = nil -- the free trial is over
	my.world.step(120)
	T.eq(my.player:GetAttribute("Pass_vip"), false)
end)

T.it("a badge once, tried again after an outage, and not when it is switched off", function()
	local my = begin(sold)
	my.world.down = true
	my.tap("Press")
	T.eq(#my.world.awarded, 0)
	my.world.down = false
	my.tap("Press")
	my.tap("Press")
	T.eq(table.concat(my.world.awarded, " "), "31")
	local off = begin(sold)
	off.world.badge[31] = "off"
	off.tap("Press")
	T.eq(#off.world.awarded, 0)
end)

T.it("group members are thanked once, others are told how", function()
	local my = begin(sold)
	my.tap("Group")
	T.eq(my.toasts(), "Join the group, then rejoin")
	my.world.member = true
	my.world.step(1)
	my.tap("Group")
	my.world.step(1)
	my.tap("Group")
	T.eq(my.player.leaderstats.Coins.Value, "500")
end)

T.it("a code through the field: spaces and small letters do not matter, twice does", function()
	local my = begin()
	local function type(text: string)
		my.tap("Code")
		local card = my.view.Popup.Card
		card.Field.Text = text
		my.world.press(card.Send)
		my.world.step(1.1)
	end
	type("welcome ")
	T.eq(my.player.leaderstats.Coins.Value, "100")
	type("WELCOME")
	T.eq(my.player.leaderstats.Coins.Value, "100")
	T.ok(string.find(my.toasts(), "You have had this one"))
	T.eq(my.view:FindFirstChild("Popup"), nil, "the field closes")
end)

T.it("playing time is counted by the server, minute by minute", function()
	local my = begin()
	my.tap("Gift")
	T.eq(my.toasts(), "In 5 min")
	my.world.step(5 * 60 + 5)
	my.tap("Gift")
	T.eq(my.player.leaderstats.Coins.Value, "50")
end)

T.it("friends on the server are worth more, until they go", function()
	local world, get = More.bare()
	local boost = get("server/FriendBoost").new(0.1, 0.15)
	local people: { any } = {}
	for i = 1, 4 do
		people[i] = rbx.Instance.new("Player")
		people[i].UserId = i
	end
	world.friends = { 1, 3, 4 } -- 2 is a stranger
	for i = 1, 4 do
		world.spawn("server", boost.come, people[i])
		world.step(2)
	end
	T.near(people[1]:GetAttribute("FriendBoost"), 1.15, 1e-9, "three friends would be 30 percent, 15 is the most")
	T.near(people[2]:GetAttribute("FriendBoost"), 1.1, 1e-9)
	T.near(people[4]:GetAttribute("FriendBoost"), 1.15, 1e-9)
	boost.go(people[3])
	T.near(people[4]:GetAttribute("FriendBoost"), 1.1, 1e-9)
	T.near(people[2]:GetAttribute("FriendBoost"), 1.1, 1e-9, "3 was not a friend of 2")
	T.eq(world.errors[1], nil)
end)

T.it("top ten: whole numbers, best first, with names, also for 250 friends", function()
	local world, get = More.bare()
	local task = world.globals.task
	local store = world.game:GetService("DataStoreService"):GetOrderedDataStore("Top")
	local top = get("server/TopLists").new(store)
	local global, friends
	local player: any = rbx.Instance.new("Player")
	player.UserId = 1
	world.spawn("server", function()
		top.put(1, 50.9)
		top.put(1, 0 / 0) -- nonsense is not taken
		top.put(1, -5)
		for i = 2, 251 do
			top.put(i, i)
		end
		top.put(404, 1e6) -- somebody whose account is gone
		top.write()
		global = top.global()
		for i = 2, 251 do
			world.friends[i - 1] = i
		end
		world.friends[1] = 9999 -- a friend without a place in the list
		friends = top.friends(player)
	end)
	world.step(120)
	T.eq(world.ordered.Top["1"], 50)
	T.eq(#global, 10)
	T.eq(global[1].name, "Player")
	T.eq(global[2].name, "Name251")
	T.eq(friends[1].userId, 251)
	T.eq(friends[10].rank, 10)
	-- an outage: the old list stays, and what could not be written is written later
	world.down = true
	world.spawn("server", function()
		top.put(1, 5000)
		top.write()
		task.wait(100)
		global = top.global()
	end)
	world.step(120)
	T.eq(#global, 10)
	T.eq(world.ordered.Top["1"], 50)
	world.down = false
	world.spawn("server", top.write)
	world.step(1)
	T.eq(world.ordered.Top["1"], 5000)
	T.eq(world.errors[1], nil)
end)

T.it("the top button opens the list", function()
	local my = begin()
	my.tap("Press")
	my.world.step(61)
	my.tap("Top")
	T.eq(my.view.Popup.Card.Place1.Who.Text, "1  Name1")
	T.eq(my.view.Popup.Card.Place1.Value.Text, "10")
end)

T.it("messages: three at most, the same one not twice, gone after a while; yes and no do what they say", function()
	local my = begin()
	local world, client = my.world, my.player.PlayerScripts.client
	world.side = "client"
	local kitFolder = my.game:GetService("ReplicatedStorage").kit
	local kit = world.require(kitFolder.Kit).new(world.require(kitFolder.Theme).Day)
	local screen = kit:screen({ name = "Second", parent = my.player.PlayerGui })
	local messages = world.require(client.Messages).new(kit, screen)
	local function count(): number
		return #screen.view.Toasts:GetChildren() - 1
	end
	for _, text in { "one", "two", "two", "three", "four" } do
		messages.toast(text, if text == "four" then "danger" else nil)
	end
	T.eq(count(), 3)
	world.step(4)
	T.eq(count(), 0)
	local sold2 = 0
	local function ask()
		messages.sure("Sell the hat?", "Sell", function()
			sold2 += 1
		end)
		return screen.view.Popup.Card.Answers
	end
	world.press(ask().No)
	T.eq(sold2, 0)
	world.press(ask().Yes)
	T.eq(sold2, 1)
	T.eq(screen.view:FindFirstChild("Popup"), nil)
	T.eq(world.errors[1], nil)
end)

T.it("the arrow follows a new body and goes away on arrival", function()
	local my = begin()
	local workspace = my.game:GetService("Workspace")
	local function body(x: number): any
		local character, root = rbx.Instance.new("Model"), rbx.Instance.new("Part")
		root.Name, root.CFrame, root.Parent, character.Parent = "HumanoidRootPart", rbx.CFrame.new(x, 3, 0), character, workspace
		my.player.Character = character
		return root
	end
	T.ok(workspace:FindFirstChild("ArrowGoal"))
	for _, x in { 0, 10 } do
		local root = body(x)
		my.world.step(1)
		T.ok(root:FindFirstChild("ArrowStart"))
	end
	local root = my.player.Character.HumanoidRootPart
	root.CFrame = rbx.CFrame.new(38, 3, 0)
	my.world.step(1)
	T.eq(workspace:FindFirstChild("ArrowGoal"), nil)
	T.eq(my.toasts(), "You found it")
	T.eq(my.world.errors[1], nil)
end)

T.it("low detail and hidden players come back exactly as they were", function()
	local world, get = More.bare()
	world.join("Ana", 1)
	world.side = "client"
	local game = world.game
	local function add(class: string, parent: any, more: any?): any
		local thing = rbx.Instance.new(class)
		for key, value in more or {} do
			thing[key] = value
		end
		thing.Parent = parent
		return thing
	end
	local workspace, lighting = game:GetService("Workspace"), game:GetService("Lighting")
	lighting.GlobalShadows = true
	local fire, dark = add("ParticleEmitter", workspace), add("ParticleEmitter", workspace, { Enabled = false })
	local kept, bloom = add("Trail", workspace), add("BloomEffect", lighting)
	fire.Enabled, kept.Enabled, bloom.Enabled = true, true, true
	kept:SetAttribute("Keep", true)
	local low = get("client/LowDetail")
	low.set(true)
	T.ok(not fire.Enabled and not bloom.Enabled and not lighting.GlobalShadows and kept.Enabled)
	local late = add("ParticleEmitter", workspace, { Enabled = true })
	More.signal(workspace, "DescendantAdded").fire(late)
	T.eq(late.Enabled, false)
	low.set(false)
	T.ok(fire.Enabled and bloom.Enabled and late.Enabled and lighting.GlobalShadows and not dark.Enabled)

	local other: any = add("Player", nil, { UserId = 2 })
	other.Character = add("Model", workspace)
	local head, human = add("Part", other.Character), add("Humanoid", other.Character)
	local before = human.DisplayDistanceType
	local me = world.player
	me.Character = add("Model", workspace)
	local mine = add("Part", me.Character, { LocalTransparencyModifier = 0 })
	local hide = get("client/HideOthers")
	hide.set(true)
	world.signals[game:GetService("Players")].PlayerAdded.fire(other) -- the stand-in knows one player at a time: so the other one comes later ...
	T.eq(head.LocalTransparencyModifier, 1)
	T.eq(human.DisplayDistanceType, rbx.Enum.HumanoidDisplayDistanceType.None)
	T.eq(mine.LocalTransparencyModifier, 0)
	world.player = other -- ... and is the one it knows from here on
	hide.set(false)
	T.eq(head.LocalTransparencyModifier, 0)
	T.eq(human.DisplayDistanceType, before)
	T.eq(world.errors[1], nil)
end)
return T.finish
