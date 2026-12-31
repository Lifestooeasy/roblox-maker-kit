-- lune run tests/run asking     (from code/)
local T = require("../tests/harness")
local Roblox = require("../tests/roblox")
local Door, Desk, Ask, Stuck = require("./src/Door"), require("./src/Desk"), require("./src/Ask"), require("./src/Stuck")

local function clock(): any
	local c = { now = 0, waits = {} }
	function c.read() return c.now end
	function c.delay(seconds, fn) table.insert(c.waits, { at = c.now + seconds, fn = fn }) return #c.waits end
	function c.cancel(i) c.waits[i].fn = function() c.wrong = "a cancelled one ran" end; c.waits[i].at = math.huge end
	function c.go(seconds)
		c.now += seconds
		for _, w in c.waits do
			if w.at <= c.now then w.at = math.huge; w.fn() end
		end
	end
	return c
end
local function spawn(f, ...) -- as task.spawn: runs until it waits
	local thread = if type(f) == "thread" then f else coroutine.create(f)
	local ok, why = coroutine.resume(thread, ...)
	assert(ok, why)
end

T.it("the door: 12 at once, then 6 a second, never more than 12 inside", function()
	local c = clock()
	local door, n = Door.new(c.read), 0
	for _ = 1, 40 do if door.enter() then n += 1; door.leave() end end
	T.eq(n, 12)
	c.go(1)
	for _ = 1, 40 do if door.enter() then n += 1; door.leave() end end
	T.eq(n, 18)
	c.go(100)
	n = 0
	for _ = 1, 12 do n += if door.enter() then 1 else 0 end
	c.go(100)
	T.ok(n == 12 and not door.enter(), "a 13th while 12 are under way")
end)

T.it("the desk: only what is known, fits and is not too often", function()
	local c, heard = clock(), {}
	local desk = Desk.new({
		buy = { checks = { function(v) return type(v) == "string" end }, run = function(who, what) return who .. what, nil, 7 end },
		dear = { checks = {}, run = function() return 1 end, atOnce = 1, aSecond = 0.1 },
		falls = { checks = {}, run = function() error("secret") end },
	}, { clock = c.read, warn = function(text) table.insert(heard, text) end })
	local ok, a, b, d = desk.ask("Ana", "buy", "Hat")
	T.ok(ok and a == "AnaHat" and b == nil and d == 7)
	T.eq(select(2, desk.ask("Ana", "buy", 5)), "bad")
	T.eq(select(2, desk.ask("Ana", "buy", "Hat", "more")), "bad")
	T.eq(select(2, desk.ask("Ana", "steal")), "unknown")
	T.eq(select(2, desk.ask("Ana", { "buy" })), "unknown")
	T.eq((desk.ask("Ana", "dear")), true)
	T.eq(select(2, desk.ask("Ana", "dear")), "busy")
	T.eq((desk.ask("Bo", "dear")), true)
	T.eq(select(2, desk.ask("Bo", "falls")), "error")
	T.ok(#heard == 1 and string.find(heard[1], "secret"))
	for _ = 1, 30 do desk.ask("Bo", "nonsense") end
	T.eq(select(2, desk.ask("Bo", "buy", "Hat")), "busy")
	desk.forget("Bo")
	T.eq((desk.ask("Bo", "buy", "Hat")), true)
end)

T.it("a request gives up after 12 seconds, and the late answer still comes", function()
	local c, late, got, answers = clock(), nil, nil, nil
	local ask = Ask.new(function()
		answers = coroutine.running()
		return coroutine.yield()
	end, { delay = c.delay, cancel = c.cancel, spawn = spawn, late = function(...) late = table.pack(...) end })
	spawn(function() got = table.pack(ask("buy", "Hat")) end)
	c.go(11)
	T.eq(got, nil)
	c.go(1)
	T.ok(got[1] == false and got[2] == "no answer")
	T.eq(late, nil)
	spawn(answers, true, 340)
	T.ok(late[1] == "buy" and late[2] == true and late[3] == 340)
	got, late = nil, nil
	spawn(function() got = table.pack(ask("buy", "Hat")) end)
	spawn(answers, true, nil, 5)
	T.ok(got[1] == true and got[3] == 5 and got.n == 3)
	c.go(60)
	T.ok(c.wrong == nil and late == nil)
end)
T.it("a call that fails, and one that answers at once", function()
	local c = clock()
	local with = { delay = c.delay, cancel = c.cancel, spawn = spawn }
	T.eq(select(2, Ask.new(function() error("gone") end, with)("x")), "lost")
	T.eq(select(2, Ask.new(function(_, n) return true, n + 1 end, with)("x", 1)), 2)
end)

T.it("stuck: three on one button or four on one spot, and nothing has changed", function()
	local c, told = clock(), {}
	local function new() told = {}; return Stuck.new(c.read, function(button, page) table.insert(told, button .. "@" .. page) end) end
	local s = new()
	for _ = 1, 3 do s.tap(0, 0, "Play", "home", "same"); c.go(1) end
	T.eq(told[1], "Play@home")
	s = new()
	for i = 1, 4 do s.tap(i, 0, nil, "home", "same") end
	T.eq(told[1], "nothing@home")
	s = new()
	for i = 1, 20 do s.tap(0, 0, "Play", "home", "seen " .. i) end -- something came of each
	for _ = 1, 20 do s.tap(0, 0, "Play", "home", "slow"); c.go(4) end
	T.eq(#told, 0)
	for _ = 1, 100 do s.tap(0, 0, "Play", "home", "same") end
	T.eq(#told, 3)
end)

T.it("a button shakes until the answer is there, and lies as before", function()
	local world = Roblox.new()
	world.modules("asking/src").Parent = world.game:GetService("ReplicatedStorage")
	world.game:GetService("GuiService").ReducedMotionEnabled = false
	local Answer = world.require(world.game:GetService("ReplicatedStorage").src.Answer)
	local slow, beat = 0, world.game:GetService("RunService").Heartbeat
	local function go(seconds) -- frames
		for _ = 1, seconds * 20 do world.step(0.05); beat.fire(0.05) end
	end
	local button = require("@lune/roblox").Instance.new("TextButton")
	button.AbsoluteSize, button.BackgroundTransparency = require("@lune/roblox").Vector2.new(150, 60), 0
	button.Rotation, button.Parent = 3, world.game:GetService("ReplicatedStorage")
	local answer = Answer.new(function() slow += 1 end)
	local stop = answer.wait(button)
	local moved = false
	for _ = 1, 20 do go(0.05); moved = moved or button.Rotation ~= 3 end
	T.ok(moved, "it does not shake")
	go(3)
	T.eq(slow, 1)
	stop(); stop()
	go(0.5)
	T.near(button.Rotation, 3, 0.001)
	answer.no(button)
	go(1)
	T.near(button.Rotation, 3, 0.001)
	T.eq(world.errors[1], nil)
end)
return T.finish
