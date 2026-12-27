local T = require("../tests/harness")
local Roblox = require("../tests/roblox")
local rbx = require("@lune/roblox")
local Crowd = require("./src/Crowd")
local Ways = require("./src/Ways")
local it, ok, eq, near = T.it, T.ok, T.eq, T.near

-- a place whose door is at point n of the ways
local function put(crowd: any, n: number, place: any): any
	local point = crowd.ways.points[n]
	place.x, place.z = place.x or point.x, place.z or point.z
	return crowd:place(place)
end
local function run(crowd: any, seconds: number, each: (() -> ())?)
	for _ = 1, seconds * 30 do
		crowd:step(1 / 30)
		if each then
			each()
		end
	end
end
-- a street of five crossings, 10 studs apart, with nothing in it
local function street(o: any?): any
	local with: any = { seed = 2, ways = Ways.grid(5, 1, 10), wants = { food = 20 }, wide = 0 }
	for key, value in o or {} do
		with[key] = value
	end
	return Crowd.new(with)
end
local function said(crowd: any): { [string]: number }
	local out = {}
	crowd.tell = function(what, _, more)
		local key = if what == "said" then more else what
		out[key] = (out[key] or 0) + 1
	end
	return out
end

-- THINKING
local WALK = { path = 1, pavement = 1 }
local function edges(ways: any): number
	local n = 0
	for _, road in ways.roads do
		n += #road
	end
	return n
end
it("a grid joins neighbours and leaves out what is closed", function()
	local ways, at = Ways.grid(3, 3, 10, 0, 0, function(c, r)
		return not (c == 2 and r == 2)
	end)
	eq(edges(ways), 8, "a ring around the hole")
	eq(at["2,2"], nil)
	eq(#ways.points[at["1,1"]].edges, 2)
end)
it("a door splits the way in front of it, and when it goes the way is whole again", function()
	local ways = Ways.new()
	local road = ways:path({ { 0, 0 }, { 40, 0 } }, { kind = "pavement" })
	local n = ways:dock(15, 6, WALK) :: number
	eq(ways.points[n].x, 15)
	eq(#ways.roads[road], 2)
	eq(ways:dock(15.2, -3, WALK), n, "two doors at one point")
	ways:undock(n)
	eq(#ways.roads[road], 2, "one door is still there")
	ways:undock(n)
	eq(#ways.roads[road], 1)
	eq(ways.roads[road][1].long, 40)
	eq(ways:dock(15, 60, WALK), nil, "too far away")
end)
it("a one-way lane sends cars round, and people do not use it", function()
	local ways = Ways.new()
	local a, b, c = ways:point(0, 0), ways:point(10, 0), ways:point(5, 10)
	ways:join(a, b, { kind = "lane", one = true })
	ways:join(b, c, { kind = "lane", one = true })
	ways:join(c, a, { kind = "lane", one = true })
	local cars, people = Ways.router(ways, { lane = 1 }), Ways.router(ways, WALK)
	eq(Ways.other(cars:step(a, b) :: any, a), b)
	eq(Ways.other(cars:step(b, a) :: any, b), c, "not against the traffic")
	eq(people:step(a, b), nil)
	eq(people:open(a), false)
	local short = ways:join(a, b, { kind = "path" })
	eq(people:far(b, a), 10, "the router has seen the change")
	ways:cut(short)
	eq(people:far(b, a), nil)
end)
it("a building of any size and turn: its door, and the roads under it", function()
	local ways = Ways.new()
	local road, beside = ways:path({ { -30, 0 }, { 30, 0 } }), ways:path({ { -30, 9 }, { 30, 9 } })
	local x, z = Ways.door(0, 0, math.pi / 2, 10)
	near(x, -5, 1e-6)
	near(z, 0, 1e-6)
	eq(table.concat(ways:under(0, 0, 0, 40, 10), " "), `{road}`)
	eq(table.concat(ways:under(0, 0, math.pi / 2, 40, 10), " "), `{road} {beside}`, "turned it lies on both")
	eq(#ways:under(0, 20, 0.3, 6, 6), 0)
end)
it("the same seed gives the same crowd, another seed another one", function()
	local function tale(seed: number): string
		local crowd = Crowd.new({ seed = seed, ways = Ways.grid(4, 4, 8) })
		put(crowd, 6, { id = 1, name = "Stall", gives = { food = 1 } })
		for _ = 1, 20 do
			crowd:join()
		end
		run(crowd, 60)
		local out = {}
		for _, p in crowd.people do
			table.insert(out, `{p.name} {p.thought} {math.floor(p.x1 * 100)} {math.floor(p.mood)}`)
		end
		return table.concat(out, "\n")
	end
	eq(tale(5), tale(5))
	ok(tale(5) ~= tale(6))
end)
it("nobody jumps: from one frame to the next only a step", function()
	local crowd = Crowd.new({ seed = 9, ways = Ways.grid(5, 5, 8), exit = 1 })
	put(crowd, 7, { id = 1, name = "Stall", gives = { food = 1 }, seats = 2 })
	put(crowd, 18, { id = 2, name = "Bench", gives = { rest = 1 }, seats = 3, x = 17, z = 27 })
	for _ = 1, 30 do
		crowd:join()
	end
	local last, most = {}, 0
	run(crowd, 120, function()
		for _, p in crowd.people do
			local x, z = Crowd.where(p, crowd.now)
			if last[p] then
				most = math.max(most, math.sqrt((x - last[p][1]) ^ 2 + (z - last[p][2]) ^ 2))
			end
			last[p] = { x, z }
		end
	end)
	ok(most > 0.05 and most <= 4 * 1.25 / 30 + 1e-6, `the longest step was {most}`)
end)
it("the thoughts are spread: about one each a second, never all in one frame", function()
	local crowd = street()
	for _ = 1, 60 do
		crowd:join()
	end
	local most, before = 0, 0
	run(crowd, 10, function()
		most = math.max(most, crowd.thinks - before)
		before = crowd.thinks
	end)
	near(crowd.thinks, 600, 2)
	ok(most <= 3, `{most} in one frame`)
	crowd:step(30) -- the device hung for half a minute
	ok(crowd.thinks - before <= 60, "nobody thinks twice to catch up")
end)
it("who is hungry walks to the food, pays, and is glad", function()
	local crowd = street()
	local heard, paid = said(crowd), 0
	put(crowd, 5, { id = "stall", name = "Stall", gives = { food = 1 }, price = 3, says = { "I love this donut!" } })
	local p = crowd:join({ point = 1, money = 10, mood = 50 })
	p.wants.food = 1
	local tell = crowd.tell
	crowd.tell = function(what, who, more)
		paid += if what == "paid" then more else 0
		tell(what, who, more)
		if what == "said" and more == "love:food" then
			eq(who.thought, "I love this donut!")
			ok(who.mood > 50 and who.wants.food < 0.05)
		end
	end
	run(crowd, 25)
	eq(paid, 3)
	eq(p.money, 7)
	eq(heard["love:food"], 1)
	eq(p.from.id, "stall")
end)
it("without food they say so, and the report puts it first", function()
	local crowd = street()
	for _ = 1, 10 do
		crowd:join()
	end
	run(crowd, 30)
	eq(crowd:report()[1].about, "no:food")
	ok(crowd:mood() < 60)
end)
it("a queue: one is served, the others stand in line, too long a line sends people away", function()
	local crowd = street()
	local heard = said(crowd)
	local place = put(crowd, 3, { id = 1, name = "Stall", gives = { food = 1 }, secs = 20, longest = 3 })
	for _ = 1, 7 do
		crowd:join({ point = 3, mood = 60 }).wants.food = 1
	end
	run(crowd, 12)
	eq(#place.guests, 1)
	eq(#place.queue, 3)
	for i, p in place.queue do
		near((Crowd.where(p, crowd.now)), crowd.ways.points[3].x - 1.5 * i, 0.01)
	end
	ok(heard.line >= 3, "three found it too long")
	run(crowd, 60)
	ok(heard.wait or heard["love:food"] >= 2)
end)
it("whoever cannot pay goes home, if there is a way out", function()
	local crowd = street({ exit = 1 })
	local heard = said(crowd)
	put(crowd, 4, { id = 1, name = "Stall", gives = { food = 1 }, price = 50 })
	crowd:join({ point = 2, money = 5 }).wants.food = 1
	run(crowd, 40)
	eq(heard.broke, 1)
	eq(heard.gone, 1)
	eq(#crowd.people, 0)
end)
it("a far walk is complained about, a bad smell too", function()
	local crowd = street({ far = 20 })
	local heard = said(crowd)
	put(crowd, 5, { id = 1, name = "Stall", gives = { food = 1 } })
	put(crowd, 3, { id = 2, name = "Bins", gives = {}, smells = 6 })
	local p = crowd:join({ point = 1 })
	p.wants.food, p.said = 1, 0
	run(crowd, 4)
	eq(heard.far, 1)
	p.said = 0
	run(crowd, 6)
	eq(heard.smell, 1)
end)
it("a home is only for those who live there", function()
	local crowd = street({ wants = { rest = 20 } })
	put(crowd, 5, { id = "a", name = "House", gives = { rest = 1 }, only = true, inside = true })
	local owner, guest = crowd:join({ home = "a" }), crowd:join({ point = 5 })
	eq(crowd:choose(owner, "rest").id, "a")
	eq(crowd:choose(guest, "rest"), nil)
end)

-- PLAYING
it("lifted, carried, put down next to what they wanted: thanks, and in they go", function()
	local crowd = street()
	local place = put(crowd, 5, { id = 1, name = "Stall", gives = { food = 1 }, secs = 60 })
	local p = crowd:join({ point = 1, mood = 50 })
	p.wants.food = 0.9
	crowd:lift(p)
	run(crowd, 5)
	eq(p.about, "held")
	crowd:carry(p, 39, 1)
	eq((Crowd.where(p, crowd.now)), 39)
	eq(crowd:drop(p), place)
	eq(p.about, "thanks")
	run(crowd, 3)
	eq(place.guests[1], p)
	eq(crowd:drop(p), nil, "only who is held can be dropped")
end)
it("lifted out of a queue, the others close up", function()
	local crowd = street()
	local place = put(crowd, 3, { id = 1, name = "Stall", gives = { food = 1 }, secs = 60 })
	for _ = 1, 4 do
		crowd:join({ point = 3 }).wants.food = 1
	end
	run(crowd, 5)
	local second = place.queue[2]
	crowd:lift(place.queue[1])
	eq(place.queue[1], second)
	run(crowd, 2)
	near((Crowd.where(second, crowd.now)), crowd.ways.points[3].x - 1.5, 0.01)
end)
it("something new: those nearby cheer and then go on, those far away do not", function()
	local crowd = street()
	local close, far = crowd:join({ point = 1 }), crowd:join({ point = 5 })
	eq(crowd:celebrate(0, 3, 8), 1)
	ok(close.cheer > crowd.now and far.cheer <= crowd.now)
	eq(close.about, "new")
	run(crowd, 12)
	ok(close.cheer < crowd.now and close.till > crowd.now - 1, "goes on afterwards")
end)
it("the way goes under their feet: they find the nearest one, and doors do too", function()
	local ways = Ways.new()
	local near1, far1 = ways:path({ { 0, 0 }, { 60, 0 } }), ways:path({ { 0, 12 }, { 60, 12 } })
	ways:path({ { 0, 0 }, { 0, 12 } })
	local crowd = Crowd.new({ seed = 3, ways = ways, wants = { food = 20 } })
	local place = crowd:place({ id = "a", name = "A", x = 30, z = 4, gives = { food = 1 }, seats = 9, inside = true })
	eq(ways.points[place.point].z, 0)
	for _ = 1, 25 do
		crowd:join()
	end
	run(crowd, 40)
	ways:cut(near1)
	run(crowd, 40)
	eq(ways.points[place.point].z, 12)
	for _, p in crowd.people do
		ok(p.at or ways.points[p.node].z > 0 or ways.points[p.node].x == 0, "walks on a way that is not there")
	end
	ok(crowd:inside("a") > 0)
	ways:cut(far1)
	crowd:remove("a")
	run(crowd, 20)
	for _, p in crowd.people do
		ok(math.abs((Crowd.where(p, crowd.now))) < 1, "all are on the last way")
	end
end)
it("no path leads there: they say so, and with a path they go", function()
	local ways = Ways.new()
	ways:path({ { 0, 0 }, { 30, 0 } })
	local crowd = Crowd.new({ seed = 3, ways = ways, wants = { food = 20 } })
	local heard = said(crowd)
	crowd:place({ id = "a", name = "A", x = 30, z = 50, gives = { food = 1 }, seats = 9 })
	for _ = 1, 5 do
		crowd:join()
	end
	run(crowd, 25)
	ok(heard.lost and not heard["no:food"] and not heard.used)
	ways:path({ { 30, 0 }, { 30, 48 } })
	run(crowd, 60)
	ok(heard.used)
end)
it("after a change only a few maps are worked out in a frame", function()
	local ways = Ways.grid(8, 8, 10)
	local crowd = Crowd.new({ seed = 3, ways = ways, wants = { food = 20 } })
	for i = 1, 30 do
		crowd:place({ id = i, name = "A", x = i * 2, z = i * 2 + 3, gives = { food = 1 }, seats = 3 })
	end
	for _ = 1, 100 do
		crowd:join().wants.food = 1
	end
	local before = crowd.router.made
	run(crowd, 30, function()
		ok(crowd.router.made - before <= Crowd.MAPS)
		before = crowd.router.made
	end)
	ok(before > 5)
end)
it("a gate that is shut keeps them at the crossing", function()
	local ways, open = Ways.new(), false
	ways:path({ { 0, 0 }, { 10, 0 } })
	ways:path({ { 10, 0 }, { 20, 0 } }, { kind = "crossing" })
	local crowd = Crowd.new({ seed = 3, ways = ways, wants = { food = 20 }, gate = function(edge)
		return open or edge.kind ~= "crossing"
	end })
	crowd:place({ id = "a", name = "A", x = 20, z = 3, gives = { food = 1 }, secs = 99 })
	local p = crowd:join({ point = 1 })
	p.wants.food = 1
	run(crowd, 20)
	ok(Crowd.where(p, crowd.now) < 11)
	open = true
	run(crowd, 10)
	eq(p.at, crowd.places.a)
end)
it("a want that takes no time is an error at once", function()
	T.breaks(function()
		Crowd.new({ ways = Ways.grid(2, 2, 5), wants = { food = 0 } })
	end)
end)

-- DRAWING, in the stand-in for Roblox
local world = Roblox.new()
local calls, last = 0, 0
rbx.implementMethod("Workspace", "BulkMoveTo", function(_, parts, cframes)
	eq(#parts, #cframes, "as many places as parts")
	calls += 1
	last = #parts
	for i, part in parts do
		part.CFrame = cframes[i]
	end
end)
world.side = "client"
local folder = world.modules("crowds/src")
local Shared, Walkers, Bubble = world.require(folder.Crowd), world.require(folder.Walkers), world.require(folder.Bubble)
-- (by angles: CFrame.lookAt of Lune 0.10 looks the wrong way round)
local camera = { CFrame = rbx.CFrame.new(20, 40, 50) * rbx.CFrame.Angles(math.rad(-49), 0, 0), FieldOfView = 60, ViewportSize = rbx.Vector2.new(844, 390) }
local function drawn(count: number, most: number, o: any?): (any, any)
	local crowd = Shared.new({ seed = 5, ways = world.require(folder.Ways).grid(6, 5, 8) })
	for _ = 1, count do
		crowd:join()
	end
	local with: any = { crowd = crowd, parent = world.game:GetService("Workspace"), most = most }
	for key, value in o or {} do
		with[key] = value
	end
	return crowd, Walkers.new(with)
end
local function frames(crowd: any, walkers: any, n: number, eye: any?, dt: number?)
	for _ = 1, n do
		crowd:step(dt or 1 / 60)
		walkers:frame(dt or 1 / 60, eye or camera)
	end
end

it("one call a frame, two parts each, and they touch nothing", function()
	local crowd, walkers = drawn(20, 200)
	calls = 0
	frames(crowd, walkers, 10)
	eq(calls, 10)
	local parts = walkers.folder:GetChildren()
	eq(#parts, 40)
	for _, part in parts do
		ok(part.Anchored and not part.CanCollide and not part.CanTouch and not part.CanQuery and not part.CastShadow)
	end
	eq(#walkers.folder:GetDescendants(), 40, "no Humanoid, no joints, nothing else")
	local p = crowd.people[1]
	local x, z = Shared.where(p, crowd.now)
	near(walkers:part(p).CFrame.X, x, 1.5)
	near(walkers:part(p).CFrame.Z, z, 1.5)
end)
it("never more bodies than the budget, however many people there are", function()
	local crowd, walkers = drawn(150, 60)
	frames(crowd, walkers, 300)
	eq(#walkers.bodies, 60)
	eq(#walkers.folder:GetChildren(), 120)
end)
it("a slow device gets fewer people, and gets them back when it is fast again", function()
	local crowd, walkers = drawn(100, 100)
	frames(crowd, walkers, 60, nil, 1 / 60)
	eq(walkers.now, 100)
	frames(crowd, walkers, 100, nil, 1 / 12)
	ok(walkers.now < 60 and walkers.now >= 20, `{walkers.now}`)
	eq(#walkers.bodies, walkers.now)
	frames(crowd, walkers, 60 * 150, nil, 1 / 60)
	eq(walkers.now, 100)
end)
it("30 frames a second is not slow", function()
	local crowd, walkers = drawn(50, 50)
	frames(crowd, walkers, 600, nil, 1 / 30)
	eq(walkers.now, 50)
end)
it("far away: not every frame. Behind the camera: not at all", function()
	local crowd, walkers = drawn(40, 200, { near = 80 })
	frames(crowd, walkers, 5)
	eq(last, 80)
	local far = { CFrame = camera.CFrame * rbx.CFrame.new(0, 0, 400), FieldOfView = 60, ViewportSize = camera.ViewportSize }
	frames(crowd, walkers, 1, far)
	ok(last <= 24, `{last} parts moved from 400 studs away`)
	local behind = { CFrame = camera.CFrame * rbx.CFrame.Angles(0, math.pi, 0), FieldOfView = 60, ViewportSize = camera.ViewportSize }
	calls = 0
	frames(crowd, walkers, 5, behind)
	eq(walkers.moved, 0)
	eq(calls, 0)
end)
it("whoever is inside a building is not to be seen, and cannot be tapped", function()
	local crowd, walkers = drawn(1, 10)
	put(crowd, 1, { id = 1, name = "House", gives = { food = 1 }, inside = true, secs = 30 })
	local p = crowd.people[1]
	p.wants.food = 1
	frames(crowd, walkers, 60 * 20)
	ok(Shared.hidden(p, crowd.now))
	eq(walkers:part(p), nil)
	local x, z = Shared.where(p, crowd.now)
	eq(walkers:hit({ Origin = rbx.Vector3.new(x, 50, z), Direction = rbx.Vector3.new(0, -1, 0) }), nil)
end)
it("the finger finds the right one, and nobody beside them", function()
	local crowd, walkers = drawn(2, 10)
	local a, b = crowd.people[1], crowd.people[2]
	crowd:lift(a)
	crowd:lift(b)
	crowd:carry(a, 10, 10)
	crowd:carry(b, 13, 10)
	frames(crowd, walkers, 2)
	local function tap(x: number, z: number): any
		local from = camera.CFrame.Position
		return walkers:hit({ Origin = from, Direction = rbx.Vector3.new(x, 1.5, z) - from }, walkers:finger(camera, 10))
	end
	eq(tap(10, 10), a)
	eq(tap(12.6, 10), b)
	eq(tap(30, 10), nil)
end)
it("held they hang in the air and flail, dropped they land", function()
	local crowd, walkers = drawn(1, 10)
	local p = crowd.people[1]
	crowd:lift(p)
	local up, _, _, roll = Walkers.pose(p, 1, 3)
	local _, _, _, later = Walkers.pose(p, 1.1, 3)
	ok(up > 2 and roll ~= later)
	crowd:drop(p)
	frames(crowd, walkers, 30)
	near((Walkers.pose(p, crowd.now, 3)), 0, 0.01)
end)
it("a body of your own: one part, handed on only to the same look", function()
	local made = 0
	local crowd, walkers = drawn(40, 25, {
		look = function(p)
			return p.shirt
		end,
		make = function()
			made += 1
			return { { part = rbx.Instance.new("Part"), at = rbx.CFrame.new(0, 1.5, 0) } }
		end,
	})
	frames(crowd, walkers, 60 * 20)
	eq(#walkers.folder:GetChildren(), 25)
	for p, body in walkers.of do
		eq(body.look, p.shirt)
	end
	ok(made >= 25)
end)
it("one bubble for all: it changes its owner, follows, and shuts", function()
	local crowd, walkers = drawn(3, 10)
	local bubble = Bubble.new(world.game:GetService("ReplicatedStorage"), { food = "F" })
	frames(crowd, walkers, 2)
	for _, p in crowd.people do
		bubble:show(p)
		bubble:frame(walkers)
		ok(string.find(bubble.title.Text, p.name, 1, true))
		ok(string.find(bubble.wants.Text, "F ", 1, true))
		eq(bubble.gui.Adornee, walkers:part(p))
		ok(bubble.gui.Enabled)
	end
	bubble:show(nil)
	ok(not bubble.gui.Enabled)
end)
it("the example for Roblox runs: it is built, one tap on the ground builds a snack bar, one on a person opens the bubble", function()
	local fs = require("@lune/fs")
	world.globals.workspace:ClearAllChildren() -- the crowds of the tests before
	local input = world.game:GetService("UserInputService")
	local fire = {}
	for _, name in { "InputBegan", "InputChanged", "InputEnded" } do
		rbx.implementProperty("UserInputService", name, function()
			return { Connect = function(_, fn)
				fire[name] = fn
			end }
		end)
	end
	local aim = rbx.Vector3.zero -- where on the ground the finger points
	rbx.implementMethod("Camera", "ScreenPointToRay", function(eye)
		return { Origin = eye.CFrame.Position, Direction = aim - eye.CFrame.Position }
	end)
	local eye = rbx.Instance.new("Camera")
	eye.CFrame, eye.FieldOfView, eye.ViewportSize = rbx.CFrame.new(48, 90, 130) * rbx.CFrame.Angles(math.rad(-49), 0, 0), 60, camera.ViewportSize
	world.globals.workspace.CurrentCamera = eye
	input.PreferredInput = rbx.Enum.PreferredInput.Touch
	local scripts = rbx.Instance.new("Folder")
	scripts.Name, scripts.Parent = "StarterPlayerScripts", world.game:GetService("StarterPlayer")
	local source = rbx.Instance.new("LocalScript")
	source.Name, source.Source, source.Parent = "Example", fs.readFile("crowds/example.client.luau"), scripts
	local modules = world.modules("crowds/src")
	modules.Name, modules.Parent = "Crowds", scripts
	world.join("Ana", 1)
	eq(#world.errors, 0, world.errors[1])
	local step = world.game:GetService("RunService").RenderStepped
	for _ = 1, 120 do
		step.fire(1 / 60)
	end
	local drawnParts = world.globals.workspace:FindFirstChild("Crowd")
	eq(#drawnParts:GetChildren(), 120, "60 people on a phone, two parts each")
	local function bars(): number
		local n = 0
		for _, part in world.globals.workspace:GetChildren() do
			n += if part.Name == "Snack Bar" then 1 else 0
		end
		return n
	end
	local function tap(at: any)
		aim = at
		local finger = { UserInputType = rbx.Enum.UserInputType.Touch, Position = rbx.Vector3.new(100, 100, 0) }
		fire.InputBegan(finger, false)
		fire.InputEnded(finger)
		step.fire(1 / 60)
	end
	local before = bars()
	tap(rbx.Vector3.new(90, 0, -60))
	eq(bars(), before + 1)
	eq(#world.errors, 0, world.errors[1])
	tap(drawnParts:GetChildren()[1].CFrame.Position)
	eq(bars(), before + 1, "a tap on a person builds nothing")
	local bubble = world.player.PlayerGui.CrowdBubble
	ok(bubble.Enabled)
end)
it("nothing went wrong on the side", function()
	eq(#world.errors, 0, world.errors[1])
end)

return T.finish
