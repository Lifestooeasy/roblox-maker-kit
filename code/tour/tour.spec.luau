--!nocheck
-- lune run tests/run tour   (from code/) the rules of the tour kit: Tour, Ledger, Wording, Cast, Places, Motion, Way, Figure, Body.
-- Every check is a rule asked twice: of the real thing (it must hold) and of one that is deliberately broken (it must be caught). A rule that catches nothing is itself an error.
local T = require("../tests/harness")
local Vector3 = require("@lune/roblox").Vector3
local Tour, Ledger, Wording = require("./src/Tour"), require("./src/Ledger"), require("./src/Wording")
local Cast = require("./src/Cast")
local Places, Motion, Way, Figure = require("./src/Places"), require("./src/Motion"), require("./src/Way"), require("./src/Figure")
local Seat = require("./src/Seat")

local function check(name, rule, good, broken) -- rule(input) -> nil, or what is wrong
	T.it(name, function()
		local said = rule(good)
		if said then
			error(said, 0)
		end
	end)
	T.it(`{name}: the broken input is caught`, function()
		local fine, caught = pcall(rule, broken)
		if fine and not caught then
			error("nobody noticed", 0)
		end
	end)
end

-- a play: steps, facts that change at a second, and all events with their time
local function play(o) -- { steps, seconds, at = { [second] = function(world) }, tour = Tour (or a broken one) }
	local world = { saved = {}, busy = false, tips = true, facts = {} }
	if o.before then o.before(world) end
	local tour = (o.tour or Tour).new(o.steps(world), { saved = function() return world.saved end, busy = function() return world.busy end, tips = function() return world.tips end }, o.with)
	local log, fired = {}, {}
	for i = 0, o.seconds * 10 do
		local now = i / 10
		for second, f in o.at or {} do
			if now >= second and not fired[second] then
				fired[second] = true
				f(world, tour, now)
			end
		end
		for _, e in tour:tick(now) do
			table.insert(log, { t = now, kind = e.kind, id = e.step and e.step.id, what = e.what, n = e.n, early = e.early, quiet = e.quiet, again = e.again, seconds = e.seconds, tour = tour })
		end
	end
	return log, tour, world
end
local function said(log, kinds) -- "begin a, done a" of the kinds asked for
	local out = {}
	for _, e in log do
		if not kinds or table.find(kinds, e.kind) then
			table.insert(out, if e.id then `{e.kind} {e.id}` else e.kind)
		end
	end
	return table.concat(out, ", ")
end
local function fact(world, name) return function() return world.facts[name] == true end end
local function set(name) return function(world) world.facts[name] = true end end
local function step(world, id, more)
	local s = { id = id, say = "Do it now", done = fact(world, id) }
	for k, v in more or {} do s[k] = v end
	return s
end
local function same(got, want) return if got == want then nil else `"{got}" instead of "{want}"` end
local function broken(change) -- a Tour with one method spoiled
	local T = table.clone(Tour)
	T.__index = T
	function T.new(...) return setmetatable(Tour.new(...), T) end
	change(T)
	return T
end

-- ---------- Tour ----------
local abc = function(world) return { step(world, "a"), step(world, "b"), step(world, "c") } end
check("the order of steps", function(steps)
	return same(said((play({ steps = steps, seconds = 30, at = { [3] = set("a"), [9] = set("b"), [15] = set("c") } })), { "begin", "done", "end" }), "begin a, done a, begin b, done b, begin c, done c, end")
end, abc, function(world) return { step(world, "a"), step(world, "c"), step(world, "b") } end)
check("done early: thanked, never asked for", function(early)
	local log = play({ steps = abc, seconds = 20, at = { [2] = set(early), [6] = set("a") } })
	for _, e in log do
		if e.kind == "begin" and e.id == "b" then return "b was asked for although it was done" end
	end
	for _, e in log do
		if e.kind == "done" and e.id == "b" then return if e.early and not e.quiet then nil else "not told as early" end
	end
	return "b was not told"
end, "b", "c")
check("what was so when one came gets no thanks", function(quietly)
	local log = play({ steps = abc, seconds = 5, before = function(world) if quietly then world.facts.a = true end end, at = { [2] = set("a") } })
	return if log[1].kind == "done" and log[1].quiet then nil else "thanks for nothing"
end, true, false)
check("not ready is not asked for, and done only counts after it was", function(ready)
	local steps = function(world) return { step(world, "put", { ready = ready(world), done = function() return not world.facts.carries end }), step(world, "b") } end
	return same(said((play({ steps = steps, seconds = 20, at = { [8] = set("carries"), [9] = set("b"), [14] = function(world) world.facts.carries = false end } })), { "begin", "done" }), "begin b, done b, begin put, done put")
end, function(world) return fact(world, "carries") end, function() return nil end)
-- HE SUGGESTS, HE NEVER FORCES: what is on is put aside by itself, comes back once, and then never again in this visit
local function shown(o) -- { core, with } -> "begin@1 aside@13 ..."
	local out = {}
	for _, e in play({ steps = function(world) return { step(world, "a", { core = o.core }) } end, seconds = 300, with = o.with }) do
		if e.kind == "begin" or e.kind == "aside" then table.insert(out, e.kind) end
	end
	return table.concat(out, " ")
end
check("a step nobody follows goes, comes once more, and that was it", function(with)
	return same(shown({ with = with }), "begin aside begin aside")
end, {}, { most = 3 })
check("a step goes after 12 seconds, one of the core after 40", function(core)
	for _, e in play({ steps = function(world) return { step(world, "a", { core = core }) } end, seconds = 60 }) do
		if e.kind == "aside" then return if e.t > 39 and e.t < 43 then nil else `gone at {e.t}` end
	end
	return "never gone"
end, true, nil)
check("done while he is away counts all the same", function(second)
	for _, e in play({ steps = function(world) return { step(world, "a") } end, seconds = 60, at = { [second] = set("a") } }) do
		if e.kind == "done" then return if e.t > 20 and e.t < 60 then nil else `done at {e.t}` end
	end
	return "it never counted"
end, 30, 99)
local STAYS = { says = 99, drop = 99 } -- for the checks of other rules: nothing goes by itself
check("help comes at its second", function(help)
	local log = play({ steps = function(world) return { step(world, "a", { help = help, again = { "One", "Two" } }) } end, seconds = 40, with = STAYS })
	local out = {}
	for _, e in log do
		if e.kind == "help" then table.insert(out, `{e.what}{e.n}@{math.floor(e.t + 0.05)}`) end
	end
	return same(table.concat(out, " "), "hop1@8 trail1@10 again1@15 hop2@16 hop3@24 again2@30 show1@30 hop4@32 hop5@40")
end, { hop = 8, again = 15, trail = 10, show = 30 }, { hop = 9, again = 15, trail = 10, show = 30 })
check("on the way no help is needed", function(warm)
	local at = {}
	for i = 10, 90 do at[i / 10] = function(_, tour) if warm then tour:warm() end end end
	for _, e in play({ steps = abc, seconds = 12, at = at }) do
		if e.kind == "help" then return `help at {e.t}` end
	end
	return nil
end, true, false)
check("patience, and it comes back", function(patience)
	local steps = function(world) return { step(world, "a", { patience = patience }), step(world, "b") } end
	return same(said((play({ steps = steps, seconds = 100, with = STAYS, at = { [30] = set("b") } })), { "begin", "aside", "done" }), "begin a, aside a, begin b, done b, begin a, aside a")
end, 20, nil)
check("what he speaks of is gone: he drops it, and takes it up again", function(tells)
	local steps = function(world) return { step(world, "a", { urgent = true, ready = fact(world, "ra"), still = if tells then fact(world, "ra") else nil }) } end
	return same(said((play({ steps = steps, seconds = 40, at = { [2] = set("ra"), [10] = function(world) world.facts.ra = nil end, [20] = set("ra"), [30] = set("a") } })), { "begin", "aside", "done" }), "begin a, aside a, begin a, done a")
end, true, false)
check("tips off: nothing of it, but what one does is kept", function(tips)
	local log, tour = play({ steps = abc, seconds = 20, at = { [5] = function(world) world.tips = tips end, [8] = set("a") } })
	for _, e in log do
		if e.t > 5 and not (e.kind == "stop" or e.kind == "done" and e.quiet) then return `{e.kind} at {e.t}` end
	end
	return if tour.past.a and tour:isOpen("any") then nil else "forgotten"
end, false, true)
check("busy: the clocks stand still", function(busy)
	local log = play({ steps = abc, seconds = 25, at = { [4] = function(world) world.busy = busy end, [14] = function(world) world.busy = false end } })
	for _, e in log do
		if e.kind == "help" and e.what == "hop" then return same(math.floor(e.t + 0.05), 18) end
	end
	return "no hop at all"
end, true, false)
local function twice(T) -- 300 random plays: begin, then done, aside or stop, then the next begin; and never two at one time
	local seed = 7
	local function chance() seed = (seed * 16807) % 2147483647; return seed / 2147483647 end
	for _ = 1, 300 do
		local at = {}
		for _, id in { "a", "b", "c", "d", "ra", "rb", "rc", "rd" } do at[math.floor(chance() * 400) / 10] = set(id) end
		at[math.floor(chance() * 400) / 10 + 0.03] = function(world) world.busy = true end
		at[41] = function(world) world.busy = false end
		local log = play({ tour = T, seconds = 60, at = at, steps = function(world)
			local list = {}
			for i, id in { "a", "b", "c", "d" } do list[i] = step(world, id, { ready = if chance() < 0.5 then fact(world, "r" .. id) else nil, patience = if chance() < 0.3 then 5 else nil, urgent = id == "d" }) end
			return list
		end })
		local now = nil
		for _, e in log do
			if e.kind == "begin" then
				if now then return `{e.id} began while {now} was asked` end
				now = e.id
			elseif e.id == now and (e.kind == "done" or e.kind == "aside" or e.kind == "stop") then
				now = nil
			elseif e.kind == "help" and e.id ~= now then
				return `help for {e.id}, asked was {now}`
			end
		end
	end
	return nil
end
check("never two at once", twice, Tour, broken(function(T)
	function T.tick(self, now)
		local out = Tour.tick(self, now)
		if #out > 0 and out[1].kind == "done" and not out[1].early then table.insert(out, 1, { kind = "begin", step = self.steps[4] }) end
		return out
	end
end))
check("an urgent one does not wait, the other comes again", function(urgent)
	local steps = function(world) return { step(world, "a"), step(world, "thief", { ready = fact(world, "comes"), urgent = urgent }) } end
	return same(said((play({ steps = steps, seconds = 20, at = { [5] = set("comes"), [9] = set("thief") } })), { "begin", "stop", "done" }), "begin a, stop a, begin thief, done thief, begin a")
end, true, nil)
check("news that was asked for comes at once, each time, and in place of a wish; never in place of a step", function(asked)
	local facts = {}
	local heard, at = {}, {}
	for i = 1, 60 do
		at[i] = function(_, tour, now)
			if i % 20 == 0 and tour:hush(now) and tour:news({ say = "This way!", asked = asked, long = 9 }, now) then table.insert(heard, now) end
		end
	end
	local log = play({ seconds = 60, with = { first = 1, rest = 3, quiet = 45, says = 99, drop = 99, back = 5 }, at = at, steps = function(world)
		return { { id = "a", say = "A!", done = function() return (world.now or 0) > 0 or facts.a end, shows = 2 }, { id = "w", wish = true, say = "W!", patience = 50, done = function() return false end }, { id = "v", wish = true, say = "V!", patience = 50, done = function() return false end } }
	end })
	if #heard ~= 3 then return `came {#heard} times of 3` end
	local began = 0
	for _, e in log do began += if e.kind == "begin" and (e.id == "w" or e.id == "v") then 1 else 0 end
	if began < 2 then return `a wish came {began} times: they do not take turns` end
	return nil
end, true, false)
check("one voice: no card of the goal beside words of his", function(card)
	for _, heard in { true, false } do
		if card(true, "walker", false, heard) == heard then return `heard {heard}, card {heard}` end
	end
	if not card(true, "actor", true, false) then return "no room for him, and no card" end
	if card(true, "actor", false, false) or card(false, "walker", false, false) then return "a card although he has his tag, or is not there" end
	return nil
end, Cast.card, function(given, who, nowhere) return given and (who == "walker" or nowhere) end)
check("news only between steps, and rarely", function(quiet)
	local heard = {}
	local at = {}
	for i = 1, 100 do at[i] = function(_, tour, now) if tour:news({ say = "New!" }, now) then table.insert(heard, now) end end end
	at[20.5] = set("a")
	play({ steps = function(world) return { step(world, "a") } end, seconds = 100, at = at, with = { quiet = quiet, says = 99, drop = 99 } })
	if #heard == 0 then return "never" end
	for i, t in heard do
		if t < 20 or i > 1 and t - heard[i - 1] < 45 then return `at {t}` end
	end
	return nil
end, 45, 3)
check("a button comes with its step", function(opens)
	local steps = function(world) return { step(world, "a"), step(world, "b", { opens = opens }) } end
	local open = {}
	local _, tour = play({ steps = steps, seconds = 12, at = { [3] = function(_, tour) open[1] = tour:isOpen("Build") end, [5] = set("a") } })
	return if open[1] == false and tour:isOpen("Build") and tour:isOpen("Other") then nil else "too early, or never"
end, { "Build" }, nil)

check("several buttons of one step come one after the other", function(opens)
	local steps = function(world) return { step(world, "a", { opens = opens }) } end
	local n = {}
	local count = function(_, tour)
		local c = 0
		for _, name in { "x", "y", "z" } do
			c += if tour:isOpen(name) then 1 else 0
		end
		table.insert(n, c)
	end
	play({ steps = steps, seconds = 12, at = { [0.3] = count, [3] = count } })
	return if #n == 2 and n[1] >= 1 and n[1] < 3 and n[2] == 3 then nil else table.concat(n, " ")
end, { "x", "y", "z" }, { "x" })
check("the first wish leaves some quiet after the last step", function(first)
	local steps = function(world) return { step(world, "a"), { id = "w", say = "Ride!", wish = true, done = fact(world, "w") } } end
	for _, e in play({ steps = steps, seconds = 90, at = { [5] = set("a") }, with = { first = first } }) do
		if e.kind == "begin" and (e.id == "w" or e.id == "v") then return if e.t >= 29.9 and e.t < 33 then nil else `at {e.t}` end
	end
	return "never"
end, 25, 0)

check("nothing to do: it is over by itself", function(shows)
	local steps = function(world) return { { id = "hello", say = "Hi!", shows = shows }, step(world, "a") } end
	local log = play({ steps = steps, seconds = 6 })
	for _, e in log do
		if e.kind == "done" and e.id == "hello" then return same(math.floor(e.t * 10 + 0.5), 20) end
	end
	return "it stays"
end, 2, 4)
check("wishes: after the others, with a rest, never the same twice in a row", function(T)
	local steps = function(world) return { { id = "w1", say = "Ride!", wish = true, patience = 10, done = fact(world, "w1") }, step(world, "a"), { id = "w2", say = "Visit!", wish = true, patience = 10, done = fact(world, "w2") } } end
	local log = play({ tour = T, steps = steps, seconds = 400, at = { [5] = set("a") }, with = { rest = 20, back = 1 } })
	local last, went, n = nil, 0, 0
	for _, e in log do
		if e.kind == "begin" and e.id ~= "a" then
			n += 1
			if e.id == last then return `{e.id} twice in a row` end
			if e.t < 5 or last and e.t - went < 19.9 then return `{e.id} too soon, at {e.t}` end
			last = e.id
		elseif e.kind == "aside" then
			went = e.t
		elseif e.kind == "help" and e.id ~= "a" then
			return "it hurries"
		end
	end
	return if n >= 4 then nil else `only {n}`
end, Tour, broken(function(T)
	function T.tick(self, now) self.last = nil; return Tour.tick(self, now) end
end))
check("why, how, why: the lines take turns", function(line)
	local s = { say = "how", again = { "why", "still" } }
	return same(`{(line(s, 1))} {(line(s, 2))} {(line(s, 3))} {(line(s, 4))} {(line(s, 5))}`, "why how still how why")
end, Tour.line, function(s, n) return s.again[(n - 1) % 2 + 1] end)

-- ---------- Ledger ----------
local prices = { { id = "a", thanks = { coins = 50 } }, { id = "b" } }
check("paid once, and only what is known", function(L)
	local saved = {}
	local book = L.new(prices, saved)
	local got = `{book:finish("a")} {book:finish("a")} {book:finish("b")} {book:finish("x")} {book:finish({})} {book:left()}`
	local later = L.new(prices, saved):finish("a")
	return same(`{got} {later}`, "50 nil 0 nil nil 0 nil")
end, Ledger, (function()
	local L = table.clone(Ledger)
	L.__index = L
	function L.new(...) return setmetatable(Ledger.new(...), L) end
	function L.finish(self, id) return self.coins[id] end
	return L
end)())
check("the server may say no", function(proof)
	return if Ledger.new(prices, {}, proof):finish("a") == nil then nil else "paid without proof"
end, function() return false end, function() return true end)

-- ---------- Wording ----------
check("at most 8 words, one accent, no half brace", function(say)
	return Wording.wrong({ { id = "a", say = say, again = { "Come on, tap {Roll}!" }, done = function() return true end } })
end, "Tap {Roll} to build one more new home", "Tap {Roll} to build one more new home today")
check("no second accent", function(say) return Wording.wrong({ { id = "a", say = say, done = print } }) end, "Tap {Roll}!", "{Tap} the {cube}!")
check("other lines are counted too", function(again) return Wording.wrong({ { id = "a", say = "Go", again = { again }, done = print } }) end, "Go on", "This line has got quite a few too many words")
check("an id only once", function(id) return Wording.wrong({ { id = "a", say = "Go", done = print }, { id = id, say = "Go", done = print } }) end, "b", "a")
check("run needs a place", function(at) return Wording.wrong({ { id = "a", say = "Go", done = print, lead = "run", at = at } }) end, print, nil)
check("two lines, never inside the accent", function(say)
	return same(Wording.broken(say, function(s) return #s end, 12), "Put it on\nyour {own land}")
end, "Put it on your {own land}", "Put {it on your own} land")

-- ---------- Places ----------
local function screens(find) -- 200 random screens
	local seed, small = 11, 0
	local function chance(a, b) seed = (seed * 16807) % 2147483647; return a + seed / 2147483647 * (b - a) end
	local sizes = { { 667, 375 }, { 844, 390 }, { 1024, 768 }, { 1280, 720 } }
	for i = 1, 200 do
		local w, h = table.unpack(sizes[i % 4 + 1])
		local function box(a, b, c, d) local x, y = chance(0, w - c), chance(0, h - d); return { x, y, x + chance(a, c), y + chance(b, d) } end
		local taken = {}
		for _ = 1, math.floor(chance(3, 9)) do table.insert(taken, box(40, 30, 150, 80)) end
		local target = if i % 5 == 0 then nil else box(48, 44, 170, 80)
		local high = math.min(h * 0.31, 210)
		local spot = find({ w = w, h = h, figure = { high * 0.8, high }, bubble = { 170, 58 }, target = target, taken = taken })
		if not spot then return `screen {i}: no place` end
		small += if spot.scale < 1 then 1 else 0
		for _, o in taken do
			if not Places.free(spot.figure, { o }, 0) or not Places.free(spot.bubble, { o }, 0) then return `screen {i}: he stands on something` end
		end
		if target and not (Places.free(spot.figure, { target }, 0) and Places.free(spot.bubble, { target }, 0)) then return `screen {i}: he covers the button` end
		if not Places.free(spot.bubble, { spot.figure }, 0) then return `screen {i}: his words lie on him` end
		for _, b in { spot.figure, spot.bubble } do
			if b[1] < 0 or b[2] < 0 or b[3] > w or b[4] > h then return `screen {i}: outside` end
		end
	end
	return nil, small
end
check("a free place in 200 screens, never on a button", screens, Places.find, function(o) o.taken = {}; return Places.find(o) end)
check("no room is no place", function(taken)
	return if Places.find({ w = 667, h = 375, figure = { 90, 116 }, bubble = { 170, 58 }, taken = taken }) then "he stands there all the same" else nil
end, { { 0, 0, 667, 375 } }, {})
-- the words of somebody in the world: over his head, else beside him, never on a button, never under the card
local function words(o)
	local tick = { 380, 60, 430, 110 }
	local free, held = o.words({ head = { 400, 200 }, half = 20, w = 170, h = 50, screen = { 844, 390 }, taken = {} }), o.words({ head = { 400, 140 }, half = 20, w = 170, h = 50, screen = { 844, 390 }, taken = { tick } })
	local low = o.words({ head = { 400, 80 }, half = 20, w = 170, h = 50, screen = { 844, 390 }, strip = 90, taken = {} })
	local stays = o.words({ head = { 430, 200 }, half = 20, w = 170, h = 50, screen = { 844, 390 }, taken = {}, was = 1 })
	return if free.side ~= 0 then "not over his head" elseif not Places.free(held.box, { tick }, 0) then "on the tick" elseif low.box[2] < 90 then "under the card" elseif stays.side ~= 1 then "to and fro" else nil
end
check("words in the world, never on a button", words, { words = Places.words }, { words = function(o) o.taken = {}; return Places.words(o) end })
check("the dark goes by itself, and comes again when it is asked for", function(step)
	local glow = { shaded = true, lasts = 4 }
	if not Motion.wanes(glow, 1) then return "it is never dark" end
	for _ = 1, 10 do Motion.wanes(glow, step) end
	if Motion.wanes(glow, 0) then return "it stays dark" end
	glow.shaded, glow.lasts = true, 4
	return if Motion.wanes(glow, 0.1) then nil else "not again"
end, 1, 0)
-- a page with a show of its own (a pack is opened): he is gone in the first frame, though nothing that can be pressed lies under him
check("alone: not one frame of him before a show", function(alone)
	local he = { o = { page = function() return "boxes", alone end, taken = function() return {} end }, phase = "here", spot = {}, lies = "tokens", t0 = 5, high = 90, figure = {}, x = 400, y = 300 }
	if not Seat.turned(he) then return "he stays before it" end
	he.phase = "out"
	return if Seat.turned(he) then "he is sent away again and again" else nil
end, true, false)
check("beside the button, looking at it", function(target)
	local spot = Places.find({ w = 844, h = 390, figure = { 96, 121 }, bubble = { 170, 58 }, target = target, taken = {} })
	return if spot.looks == "right" and target[1] - spot.figure[3] <= Places.ROOM + Places.GRID and math.abs(spot.y - target[4]) < 40 then nil else `{spot.looks} {spot.x} {spot.y}`
end, { 600, 300, 760, 360 }, { 20, 300, 90, 360 })

-- ---------- Motion ----------
check("a jump begins and ends on the ground, flat first, long in the air", function(leap)
	local a, up, flat = leap(0.05)
	if a ~= 0 or up ~= 0 or flat <= 0 then return "no crouch" end
	local _, high, _ = leap(0.235)
	local _, _, long = leap(0.1)
	local along, down, _, _, done = leap(0.4)
	return if high > 0.9 and long < 0 and along == 1 and down < 0.01 and done then nil else "no arc"
end, Motion.leap, function(t) return t / 0.4, 0, 0, 0, t >= 0.4 end)
check("the wobble goes away and holds after a hitch", function(kick)
	local s = Motion.spring()
	s:kick(kick)
	local most = 0
	for _ = 1, 20 do most = math.max(most, math.abs(s:step(1 / 60))) end
	s:step(3)
	for _ = 1, 100 do s:step(1 / 60) end
	return if most > 0.05 and most < 0.4 and math.abs(s.x) < 0.005 then nil else `{most} {s.x}`
end, 5, 50)

-- ---------- Way ----------
local function lead(o) -- he runs, the one who plays walks by o.walks(t, me) -> Vector3
	local way, brain = Way.new({ Vector3.new(0, 0, 0), Vector3.new(50, 0, 0), Vector3.new(50, 0, 50) }), Way.brain()
	local s, seen, most = 0, {}, 0
	for i = 1, 60 * 60 do
		local me = way:at(s)
		local player = o.walks(i / 60, s, way)
		local gap = (me - player).Magnitude
		local mode = brain:step(1 / 60, gap, way.long - s, (way.points[3] - player).Magnitude)
		if seen[#seen] ~= mode then table.insert(seen, mode) end
		if mode == "run" then s = math.min(way.long, s + 22 / 60); most = math.max(most, gap) end
		if mode == "with" then s = math.max(0, way:near(player)) end
	end
	return table.concat(seen, " "), most
end
check("he runs ahead, waits, and is there", function(speed)
	local seen, most = lead({ walks = function(t, _, way) return way:at(math.max(0, t - 3) * speed) end })
	return if string.sub(seen, 1, 12) == "run wait run" and string.sub(seen, -5) == "there" and not string.find(seen, "with") and most < 26 then nil else `{seen} {most}`
end, 10, 0)
check("he stops at the edge of the picture, and never goes far ahead", function(sight)
	local brain, went = Way.brain(), 8
	for i = 1, 60 * 6 do
		if brain:step(1 / 60, went, 100 - went, 100, sight(went)) == "run" then went += 20 / 60 end
	end
	return if went <= 12.5 then nil else `{went} studs`
end, function(went) return { here = went < 12, next = went + 2.5 < 12 } end, function() return nil end)
check("one goes elsewhere: he comes along", function(walks)
	local seen = lead({ walks = walks })
	return if string.find(seen, "with") then nil else seen
end, function(t) return Vector3.new(-t * 8, 0, 0) end, function(t, _, way) return way:at(t * 8) end)
check("the nearest point of a way", function(point) return same(math.floor(Way.new({ Vector3.new(0, 0, 0), Vector3.new(50, 0, 0), Vector3.new(50, 0, 50) }):near(point) + 0.5), 70) end, Vector3.new(58, 0, 20), Vector3.new(20, 0, -5))

local ahead = { Vector3.new(30, 0, 0), Vector3.new(60, 0, 0) } -- only what is still before them
check("he comes to whoever plays, not to the end of a line that begins far off", function(points)
	return if Way.begin(points, Vector3.new(0, 0, 0)) == nil and Way.begin({ Vector3.new(0, 0, 2), Vector3.new(60, 0, 2) }, Vector3.new(0, 0, 0)) ~= nil then nil else "he stands where nobody is"
end, ahead, { Vector3.new(0, 0, 1), Vector3.new(60, 0, 1) })
check("he runs to a line that begins far off, and does not jump", function(points)
	local at = Vector3.new(0, 0, 0)
	local way, s = Way.join(points, at)
	if (way:at(s) - at).Magnitude > 3 then return "he jumps" end
	return if math.abs(way.long - s - 60) < 0.01 and (way:at(way.long) - Vector3.new(60, 0, 0)).Magnitude < 0.01 then nil else `{way.long - s} studs to go`
end, ahead, { Vector3.new(30, 0, 0) })

-- ---------- Figure ----------
local few = { name = "Few", sheets = { one = "rbxassetid://1" }, motions = { idle = { sheet = "one", cells = { 0, 5 }, rate = 2 }, talk = { sheet = "one", cells = { 2 }, rate = 1 } } }
check("a motion that is missing falls back", function(figure)
	for _, motion in { "look", "run", "cheer", "sit", "sign", "shock", "nothing" } do
		local plan = Figure.plan(figure, motion)
		if not plan.pictures or plan.own or not Motion.MOVES[plan.move] and plan.move ~= "nothing" then return `{motion}: {plan.move}` end
	end
	return if Figure.plan(figure, "run").move == "waddle" and Figure.plan(figure, "look").move == "lean" and Figure.plan(figure, "talk").own then nil else "it does not waddle"
end, few, { name = "None", motions = {} })
check("the cell, and its mirror", function(t)
	local plan = Figure.plan(few, "idle")
	local a, b = Figure.cell(few, plan, t), Figure.cell(few, plan, t, true)
	return if a.x == 256 and a.y == 256 and b.x == 512 and b.w == -256 then nil else `{a.x} {a.y} {b.x}`
end, 0.6, 0.1)
check("no pictures: the stand-in", function(figure) return if Figure.drawn(figure) and Figure.cell(figure, Figure.plan(figure, "run"), 1) == nil then nil else "pictures out of nothing" end, Figure.STANDIN, few)
local Body = require("./src/Body")
local function none() end
check("a real body: made for the screen and for the world", function(body)
	local figure = { name = "Real", body = body }
	return Figure.wrong(figure) or (if Body.high(figure, 6) == 2 and Figure.plan(figure, "cheer").move == "cheer" then nil else `{Body.high(figure, 6)} studs`)
end, { view = none, model = none, high = function() return 2 end }, { view = none })
check("a body turns the short way round, toward what is meant", function(from)
	local want = Body.yaw({ at = Vector3.zero, toward = Vector3.new(1, 0, 10) }, "left", "look") -- nearly behind him: his face is along -Z
	local yaw = Body.turn(from, want, 0.02)
	return if math.abs(yaw) > math.abs(from) and math.abs(Body.turn(from, want, 9) % (2 * math.pi) - want % (2 * math.pi)) < 0.001 then nil else `{from} to {yaw}, not {want}`
end, 3, 0 / 0)
check("a sheet that is not there", function(sheet) return Figure.wrong({ name = "A", sheets = { one = "x" }, motions = { idle = { sheet = sheet, cells = { 0 }, rate = 1 } } }) end, "one", "two")


-- THE GREY SCREEN --------------------------------------------------------
local Beam = require("./src/Beam")
-- the grey screen: when it is there. what is done with it -> is it still on
local function grey(o)
	local beam = Beam.new()
	beam:mean("play Play", "play")
	for _ = 1, 10 do beam:step(0.1, true) end
	if not beam.on then return "it never comes" end
	if o.beside then beam:beside(); for _ = 1, 20 do beam:step(0.1, true) end end
	for _ = 1, (o.seconds or 0) * 10 do beam:step(0.1, true) end
	if o.busy then beam:step(0.1, false) end
	if o.pressed then beam:pressed(); beam:step(1, true) end
	if o.other then beam:mean("play Map", "play") end
	return if beam.on then "it is still on" else nil
end
check("grey: one tap on anything else ends it, for good", grey, { beside = true }, {})
check("grey: it goes by itself after 8 seconds, not after 6", grey, { seconds = 8 }, { seconds = 6 })
check("grey: gone while something is bought or a round runs", grey, { busy = true }, {})
check("grey: gone when the button is pressed, and not back for the same one", grey, { pressed = true }, {})
check("grey: gone when another button is meant", grey, { other = true }, {})
check("the arrow stands on the screen, and not on the guide", function(o)
	local side = Beam.side(o.box, 844, 390, 90, o.off)
	return if side ~= o.want then side else nil
end, { box = { 700, 50, 800, 150 }, want = "bottom" }, { box = { 700, 200, 800, 300 }, off = { { 690, 100, 810, 199 } }, want = "top" })
-- his corner, with Play at the lower right of a computer, Shop at the upper left, and a phone whose lower left has a button
local function corner(o)
	local side = Seat.side(o.side, o.box, o.w, o.h, o.high)
	return if side ~= o.want then `he stands {side}` else nil
end
check("corner: Play lies in his: he takes the other one", corner, { side = "right", box = { 860, 610, 1210, 700 }, w = 1280, h = 720, high = 173, want = "left" }, { side = "right", box = { 860, 610, 1210, 700 }, w = 1280, h = 720, high = 173, want = "right" })
check("corner: a button a little beside him stays as it is (Tap on a phone)", corner, { side = "left", box = { 210, 320, 330, 362 }, w = 667, h = 375, high = 112, want = "left" }, { side = "left", box = { 90, 320, 210, 362 }, w = 667, h = 375, high = 112, want = "left" })
check("corner: a button far from it leaves him there", corner, { side = "right", box = { 20, 90, 110, 190 }, w = 1280, h = 720, high = 173, want = "right" }, { side = "right", box = { 20, 90, 110, 190 }, w = 1280, h = 720, high = 173, want = "left" })
check("corner: over the whole width he stays in his own", corner, { side = "left", box = { 20, 300, 640, 370 }, w = 667, h = 375, high = 112, want = "left" }, { side = "left", box = { 20, 300, 640, 370 }, w = 667, h = 375, high = 112, want = "right" })

return T.finish
