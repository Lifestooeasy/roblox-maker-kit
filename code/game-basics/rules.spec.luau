-- The rules without Roblox. Each one also gets what it must refuse.
local T = require("../tests/harness")
local Checks = require("./src/shared/Checks")
local Limit = require("./src/shared/Limit")
local Settings = require("./src/shared/Settings")
local Codes = require("./src/server/Codes")
local Daily = require("./src/server/Daily")
local Playtime = require("./src/server/Playtime")
local DAY = 86400

T.it("checks let through what fits, and nothing else", function()
	local name = Checks.text(5)
	for _, good in { "a", "Hello", "Äöüßé" } do
		T.ok(name(good), good)
	end
	for _, bad in { "", "Hello!", 5, true, {}, "\255\254", string.rep("x", 1e5) } :: { any } do
		T.ok(not name(bad), tostring(bad))
	end
	T.ok(not name(nil))
	local whole = Checks.whole(1, 99)
	T.ok(whole(1) and whole(99))
	for _, bad in { 0, 100, 1.5, 0 / 0, math.huge, -math.huge, "5", {} } :: { any } do
		T.ok(not whole(bad), tostring(bad))
	end
	T.ok(Checks.number(0, 1)(0.5) and not Checks.number(0, 1)(0 / 0))
	T.ok(Checks.yes(false) and not Checks.yes(nil) and not Checks.yes("true"))
	T.ok(Checks.oneOf({ "Red" })("Red") and not Checks.oneOf({ "Red" })("red") and not Checks.oneOf({ "Red" })(nil))
	T.ok(Checks.maybe(name)(nil) and Checks.maybe(name)("a") and not Checks.maybe(name)(7))
	T.eq(Checks.wrong({ name, whole }, { "a", 5 }), nil)
	T.eq(Checks.wrong({ name, whole }, { "a" }), 2, "a missing value is found")
end)

T.it("a limit counts for each player and call alone, and begins again after a second", function()
	local now = 0
	local limit = Limit.new(function()
		return now
	end)
	T.ok(limit.ok("ana", "buy", 2) and limit.ok("ana", "buy", 2))
	T.ok(not limit.ok("ana", "buy", 2), "the third in a second")
	T.ok(limit.ok("ben", "buy", 2) and limit.ok("ana", "sell", 2))
	now = 1
	T.ok(limit.ok("ana", "buy", 2))
	T.ok(not limit.ok("ana", "closed", 0))
end)

T.it("a setting is taken only when it is in the list and has the right kind", function()
	local saved: any = {}
	T.ok(Settings.put(saved, "music", 0.25) and Settings.put(saved, "lowDetail", true))
	T.eq(saved.settings.music, 0.25)
	for _, bad in { { "music", 2 }, { "music", -1 }, { "music", 0 / 0 }, { "music", true }, { "lowDetail", 1 }, { "coins", 5 }, { 7, 7 }, { "music" } } :: { any } do
		T.ok(not Settings.put(saved, bad[1], bad[2]), `{bad[1]} = {bad[2]}`)
	end
	T.eq(Settings.of(saved).music, 0.25)
end)

T.it("a save with nonsense in the settings gives the defaults", function()
	for _, nonsense in { 5, "x", { music = "loud", sounds = 9, gone = true } } :: { any } do
		local all = Settings.of({ settings = nonsense })
		T.eq(all.music, 0.5)
		T.eq(all.sounds, 1)
		T.eq(all.gone, nil)
	end
end)

T.it("a button goes through all steps and comes back", function()
	local value, seen = 0.5, {}
	for _ = 1, 5 do
		value = Settings.turn(value)
		table.insert(seen, Settings.word(value))
	end
	T.eq(table.concat(seen, " "), "75% 100% Off 25% 50%")
	T.eq(Settings.turn(0.3), 0.5, "a value between two steps goes on to the next")
	T.eq(Settings.word(Settings.turn(true)), "Off")
end)

T.it("the daily reward: once a day, better each day, from the beginning after a gap", function()
	local saved, now, rewards = {}, 20000 * DAY + 80000, { 10, 20, 30 }
	local function claim(): (any, number)
		return Daily.claim(saved, now, rewards)
	end
	T.eq(claim(), 10)
	T.eq((claim()), nil, "a second time on the same day")
	T.eq(Daily.look(saved, now).wait, DAY - 80000)
	now += DAY - 80000 -- midnight, not 24 hours
	T.eq(claim(), 20)
	now += DAY
	T.eq(claim(), 30)
	now += DAY
	local again, streak = claim()
	T.eq(again, 10, "after the last one it starts again")
	T.eq(streak, 4)
	now += 2 * DAY
	again, streak = claim()
	T.eq(streak, 1, "a day left out")
	now -= DAY
	T.eq((claim()), nil, "a clock that goes back gives nothing")
end)

T.it("a code works once, however it is typed; unknown, used and over say so", function()
	local codes, saved = Codes.new({ WELCOME = { reward = 5 }, OLD = { reward = 1, till = 100 } }), {}
	T.eq(codes.redeem(saved, " wel come ", 0), 5)
	local function why(typed: string, now: number): string?
		local _, reason = codes.redeem(saved, typed, now)
		return reason
	end
	T.eq(why("WELCOME", 0), "used")
	T.eq(why("", 0), "unknown")
	T.eq(why("OLD", 100), "over")
	T.eq(codes.redeem(saved, "old", 99), 1)
end)

T.it("a list of codes with a mistake in it is an error at the start", function()
	T.ok(string.find(T.breaks(function()
		Codes.new({ welcome = { reward = 5 } })
	end), "capital"))
	T.breaks(function()
		Codes.new({ WELCOME = {} :: any })
	end)
end)

T.it("playing time: one reward after the other, all again the next day", function()
	local playtime, saved, now = Playtime.new({ { minutes = 1, reward = "a" }, { minutes = 2, reward = "b" } }), {}, 20000 * DAY
	T.eq(playtime.claim(saved, now), nil)
	T.eq(playtime.look(saved, now).wait, 60)
	playtime.tick(saved, 130, now)
	T.eq(playtime.claim(saved, now), "a")
	T.eq(playtime.claim(saved, now), "b")
	T.eq(playtime.claim(saved, now), nil)
	T.eq(playtime.look(saved, now).wait, nil)
	T.eq(playtime.look(saved, now + DAY).wait, 60)
	T.breaks(function()
		Playtime.new({ { minutes = 5, reward = 1 }, { minutes = 5, reward = 1 } })
	end)
end)
return T.finish
