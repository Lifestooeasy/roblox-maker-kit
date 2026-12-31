--!strict
-- Tour.luau: which step is next, how long it lasts, which help is due. Pure: no Roblox, the clock is handed in.
--   local tour = Tour.new(steps, host, o?)     host: saved(), busy(), tips()     o: { gap, settle, back, quiet, rest, first, says, drop, most } seconds (Tour.GAP ...)
--     tour:tick(now) -> { event }     ten times a second; the same `now` twice does nothing. What happened, in order:
--        { kind = "begin", step }                   it is this one's turn (again: true, it was put aside before)
--        { kind = "help", step, what, n }           what: "hop" | "again" (Tour.line(step, n): what he says now) | "trail" | "show"
--        { kind = "done", step, seconds, early, quiet }     early: it was never asked for;  quiet: no thanks (it was so when we came, or tips are off)
--        { kind = "aside", step }                   nobody does it: it makes room, another may come
--        { kind = "stop", step }                    tips were turned off, or an urgent one takes over
--        { kind = "end" }                           the last one that is no wish is done       { kind = "news", news } / { kind = "over", news }
--     tour.current: the step whose turn it is, or nil     tour.resting: a page or a show, the clocks stand still
--     tour:warm()     the one who plays is on the way: no help is needed for this moment      tour:goes()     they have come one place further in this step: its seconds begin anew
--     tour:news({ say, act?, long?, asked?, still? }, now) -> boolean     something new, later: only between steps, at most one in `quiet` seconds. false: not now
--                     asked: the one who plays wants it now: neither `quiet` nor another news holds it up       still() -> boolean: false: it is over before `long`
--     tour:hush(now) -> boolean     they want something else just now: a wish makes room (it comes again), and none begins for `rest` seconds. false: a step that has to be done is on
--     tour:isOpen(name) -> boolean     may this button be there? Names that no step opens always may. Several names of one step: one after the other, SPREAD seconds apart, in the order of `opens`
-- WHICH: the first of the list that is not done, not put aside and `ready`. One that is not ready is waited for `settle` seconds before a later one comes (the server needs its moment).
-- `urgent = true`: it does not wait for its turn (a thief is here). DONE is asked from the moment `ready` was true for the first time, whether it is its turn or not: what one does on one's own counts.
-- `still = () -> boolean`: false for LOST seconds and not done: what he speaks of is gone (the loot was lost), it is put aside, and comes again as soon as it is ready.
-- HE SUGGESTS AND NEVER FORCES. A step is there for `says` seconds in which nobody follows, and never longer than `drop` seconds without anything done for it (its own `patience` instead); then it is put aside for `back` seconds, comes once more
-- (`most` times in a visit), and after that not again. What is done in the meantime counts all the same. `core = true` (what the game IS: one or two steps; only these get the grey, Stage): only `drop` counts.
-- `shows = seconds`: there is nothing to do (hello, goodbye): it is done by itself.
-- `wish = true`: only when all others are done, no hurry: the first one `first` seconds after the last step, then `rest` seconds between two, never the same one twice in a row, no help unless it brings its own.
-- HELP counts the seconds in which one neither rests nor is warm. hop comes again and again; `again` too, slower after the second time: the other lines and the first one take turns (why, how, why); trail and show once.
export type Step = { [string]: any }
export type Event = { kind: string, step: Step?, what: string?, n: number?, seconds: number?, early: boolean?, quiet: boolean?, again: boolean?, news: any? }
export type Host = { saved: () -> { [string]: boolean }, busy: (() -> boolean)?, tips: (() -> boolean)? }

local Tour = { LOST = 1.5, GAP = 1, SWAP = 0.25, SETTLE = 2, BACK = 60, QUIET = 45, REST = 40, FIRST = 25, SPREAD = 0.25, SAYS = 12, DROP = 40, MOST = 2, KNOWN = 2, NEWS = 5, HELP = { hop = 8, again = 15, trail = 10, show = 30 } }
Tour.__index = Tour

function Tour.new(steps: { Step }, host: Host, o: any?): any
	local with = o or {}
	local names: { [string]: boolean } = {}
	for _, step in steps do
		for _, name in step.opens or {} do
			names[name] = true
		end
	end
	return setmetatable({
		steps = steps, host = host, names = names,
		gap = with.gap, rest = with.rest or Tour.REST, soonest = with.first or Tour.FIRST, over = nil :: number?, heard = -math.huge, opened = {} :: { [string]: number }, wished = -math.huge, last = nil :: string?, -- when a wish went, and which
		 settle = with.settle or Tour.SETTLE, back = with.back or Tour.BACK, quiet = with.quiet or Tour.QUIET, says = with.says or Tour.SAYS, drop = with.drop or Tour.DROP, most = with.most or Tour.MOST,
		past = table.clone(host.saved()), -- done
		could = {} :: { [string]: boolean }, -- was ready once
		aside = {} :: { [string]: number }, -- until when
		begun = {} :: { [string]: number }, -- seconds it was shown, in all
		times = {} :: { [string]: number }, -- how often it was shown and not done
		current = nil :: Step?, resting = false, lately = nil :: any, -- news
		now = nil :: number?, first = true, cool = 0, unready = nil :: number?, spent = 0, since = 0, stands = 0, cold = 0, warmed = false, given = {} :: { [string]: number },
		told = -math.huge, shown = false, ended = false,
	}, Tour)
end

local function may(self: any, step: Step): boolean -- ready, and remembers it
	local yes = step.ready == nil or step.ready() == true
	if yes then
		self.could[step.id] = true
	end
	return yes
end
local function free(self: any, step: Step, now: number): boolean -- neither done nor put aside, for now or for good
	return not self.past[step.id] and (self.aside[step.id] or 0) <= now and (self.times[step.id] or 0) < self.most
end
local function rests(self: any, step: Step)
	if self.spent - self.since >= Tour.KNOWN then
		self.times[step.id] = (self.times[step.id] or 0) + 1
	end
	if step.wish then
		self.wished, self.last = self.now, step.id
	end
end
local function quits(self: any, out: { Event }, kind: string)
	local step = self.current
	if step then
		self.current = nil
		rests(self, step)
		table.insert(out, { kind = kind, step = step, seconds = self.spent })
	end
end
local function finished(self: any, out: { Event }, tips: boolean) -- everything that is done, asked for or not
	for _, step in self.steps do
		local id, mine = step.id, step == self.current
		if not self.past[id] and (mine or self.could[id] or may(self, step)) and (step.done and step.done() == true or mine and step.shows and self.spent - self.since >= step.shows) then
			self.past[id] = true
			table.insert(out, { kind = "done", step = step, seconds = self.begun[id] or 0, early = self.begun[id] == nil, quiet = self.first or not tips })
			if mine then
				self.current, self.cool = nil, self.gap or if step.thanks then Tour.GAP else Tour.SWAP -- he is glad first
				rests(self, step)
			end
		end
	end
end
local function helps(self: any, out: { Event }, step: Step)
	local help = step.help or if step.wish then {} else Tour.HELP
	local function due(what: string, n: number, most: number)
		if n > (self.given[what] or 0) and n <= most then
			self.given[what] = n
			table.insert(out, { kind = "help", step = step, what = what, n = n })
		end
	end
	if help.hop then
		due("hop", self.cold // help.hop, math.huge)
	end
	if help.again then
		local n = self.cold // help.again
		due("again", if n <= 2 then n else 2 + (n - 2) // 2, math.huge)
	end
	if help.trail then
		due("trail", self.cold // help.trail, 1)
	end
	if help.show then
		due("show", self.cold // help.show, 1)
	end
end
local function pick(self: any, now: number): Step? -- whose turn is it
	for _, step in self.steps do
		if not step.wish and free(self, step, now) then
			if may(self, step) then
				self.unready = nil
				return step
			end
			self.unready = self.unready or now
			if now - (self.unready :: number) < self.settle then
				return nil
			end
		end
	end
	if self.over and not self.lately and now - self.over >= self.soonest and now - self.wished >= self.rest and now - self.heard >= self.rest then
		for _, step in self.steps do
			if step.wish and step.id ~= self.last and free(self, step, now) and may(self, step) then
				return step
			end
		end
	end
	return nil
end

function Tour.tick(self: any, now: number): { Event }
	local out: { Event } = {}
	local dt = now - (self.now or now)
	if dt <= 0 and self.now then
		return out
	end
	self.now = now
	local tips = self.host.tips == nil or self.host.tips() ~= false
	self.resting = self.host.busy ~= nil and self.host.busy() == true
	local step: Step? = self.current
	if step and not self.resting then
		self.spent += dt
		self.begun[step.id] = self.spent
		self.cold += if self.warmed then 0 else dt
		self.stands += dt
	end
	self.warmed = false
	finished(self, out, tips)
	self.first = false
	if not self.over and self:left() == 0 then
		self.over = now
	end
	if not tips then
		quits(self, out, "stop")
		self.lately = nil
		return out
	end
	if self.resting then
		return out
	end
	self.cool = math.max(0, self.cool - dt)

	step = self.current
	if step then
		for _, other in self.steps do
			if other.urgent and not step.urgent and free(self, other, now) and may(self, other) then
				quits(self, out, "stop")
				self.cool = 0
				break
			end
		end
	end
	step = self.current
	if step and step.still and step.still() == false then -- what he speaks of is gone: he does not go on about it
		self.lost = self.lost or now
		if now - self.lost >= Tour.LOST then
			quits(self, out, "aside") -- it may come again as soon as it is ready
			self.cool = 0
		end
	else
		self.lost = nil
	end
	step = self.current
	if step and not step.shows and (self.stands >= (step.patience or self.drop) or not step.core and self.cold >= self.says) then
		self.aside[step.id] = now + self.back
		quits(self, out, "aside")
		self.cool = 0
	end
	step = self.current
	if step then
		helps(self, out, step)
		return out
	end

	if self.lately then
		local still = self.lately.news.still
		if now >= self.lately.till or still and still() == false then
			table.insert(out, { kind = "over", news = self.lately.news })
			self.lately = nil
		end
	end
	if self.cool > 0 then
		return out
	end
	local nextOne: Step? = nil
	for _, other in self.steps do
		if other.urgent and free(self, other, now) and may(self, other) then
			nextOne = other
			break
		end
	end
	nextOne = nextOne or pick(self, now)
	if nextOne then
		if self.lately then
			table.insert(out, { kind = "over", news = self.lately.news })
			self.lately = nil
		end
		local before = self.begun[nextOne.id]
		self.current, self.shown, self.unready = nextOne, true, nil
		self.spent, self.since, self.cold, self.given = before or 0, before or 0, 0, {}
		self.stands = 0
		self.begun[nextOne.id] = self.spent
		self.opened[nextOne.id] = self.opened[nextOne.id] or now
		table.insert(out, { kind = "begin", step = nextOne, again = before ~= nil })
	elseif self.shown and not self.ended and self:left() == 0 then
		self.ended = true
		self.told = now
		table.insert(out, { kind = "end" })
	end
	return out
end

function Tour.warm(self: any)
	self.warmed = true
end
function Tour.goes(self: any)
	self.cold, self.stands, self.given = 0, 0, {}
end
function Tour.line(step: Step, n: number): (string, number) -- what he says the n-th time after the first, and which of the other lines it is (0: the first line again)
	local again = step.again or {}
	if #again == 0 or n % 2 == 0 then
		return step.say, 0
	end
	local i = 1 + (n - 1) // 2 % #again
	return again[i], i
end
function Tour.left(self: any): number -- without the wishes, and without what he does not speak of any more
	local n = 0
	for _, step in self.steps do
		n += if self.past[step.id] or step.wish or (self.times[step.id] or 0) >= self.most then 0 else 1
	end
	return n
end
function Tour.news(self: any, news: any, now: number): boolean
	if self.current or self.resting or self.cool > 0 or self.host.tips and self.host.tips() == false then
		return false
	elseif not news.asked and (self.lately or now - self.told < self.quiet) then
		return false
	end
	self.told, self.heard, self.lately = now, now, { news = news, till = now + (news.long or Tour.NEWS) }
	return true
end
function Tour.hush(self: any, now: number): boolean
	local step = self.current
	if step and (not step.wish or step.urgent) then
		return false
	end
	if step then
		rests(self, step)
	end
	self.current, self.heard = nil, now
	return true
end
function Tour.isOpen(self: any, name: string): boolean
	if not self.names[name] or self.host.tips and self.host.tips() == false then
		return true
	end
	for _, step in self.steps do
		local at, since = table.find(step.opens or {}, name), self.opened[step.id]
		if at and since then -- in this play: one after the other
			return self.now - since >= (at - 1) * Tour.SPREAD - 1e-6
		elseif at and self.past[step.id] then
			return true
		end
	end
	return false
end
return Tour
