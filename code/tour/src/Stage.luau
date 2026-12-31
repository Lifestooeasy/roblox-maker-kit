--!strict
-- Stage.luau: the whole tour. The only file a game calls:
--   local stage = Stage.new({ steps = Steps, figure = Figure, look = { accent = ... }, host = Host })     it begins by itself. What the four are: README.md
--     stage:door(name, button)       a button that a step `opens`: from now on the tour says when it is there (hand it in again when the screen is built anew)
--     stage:news({ say, act?, picture?, at?, long?, asked?, still? }) -> boolean     something new, after the last step: he comes, says it, goes. false: not now
--                      at() -> { ui } he stands beside it, { world, way? } he runs ahead to it       asked: the one who plays wants it now (Tour.news)
--     stage:hush() -> boolean     they want something else just now: a wish of his makes room
--     stage:moment(motion, words?) -> was he there   something happens in the game and he takes part: "shock", "cheer" ..., or "flat": it landed on him
--     stage:warm()     the one who plays is on the way (the tour sees by itself when they come nearer)       stage:again()     he says it once more       stage:pause(on)       stage:destroy()
--     stage.idle = () -> { ui }?     a button that glows (no grey, no words) as long as nothing else is on
--     stage.tour: Tour (which step, what is done, isOpen)
-- WHO: a step with a button (`at().ui`) or without a place: Actor, on the screen. A place in the world: Walker. Never both: the one goes, then the other comes. `big` in the world: Actor says it large, then he jumps down into the world.
-- The card of the goal is there while he is in the world, or has no room on the screen; otherwise the tag at his side says the same. ONE VOICE: never beside words of his (Cast.card).
local Host, Tour, Figure, Wording, Look, Ground = require("./Host"), require("./Tour"), require("./Figure"), require("./Wording"), require("./Look"), require("./Ground")
local Cast, Layers, Actor, Walker, Thanks = require("./Cast"), require("./Layers"), require("./Actor"), require("./Walker"), require("./Thanks")
local Spotlight, Places = require("./Spotlight"), require("./Places")
local Glow, Trail, Goal, Show, Doors = require("./Glow"), require("./Trail"), require("./Goal"), require("./Show"), require("./Doors")
local Run, Players = game:GetService("RunService"), game:GetService("Players")
local TICK = 0.1 -- seconds between two questions to the Tour
local STAYS = 2 -- seconds he is still there after the last thing was done
local CALLED = 0.35 -- so long a page has to be open, or the place to have changed from button to world, before he minds
local place, picture, guide, orders, send, dismiss = Cast.place, Cast.picture, Cast.guide, Cast.orders, Cast.send, Cast.dismiss
local Stage = {}
Stage.__index = Stage

function Stage.new(o: any): any
	local figure, look, host = o.figure or Figure.STANDIN, Look.with(o.look), Host.whole(o.host or {})
	local wrong = Wording.wrong(o.steps) or Figure.wrong(figure)
	if wrong and Run:IsStudio() then
		error(`tour: {wrong}`, 2)
	elseif wrong then
		warn(`tour: {wrong}`)
	end
	local gui = o.gui or Players.LocalPlayer:WaitForChild("PlayerGui")
	local layers = Layers.new(gui, look, host)
	local self = setmetatable({ steps = o.steps, figure = figure, look = look, host = host, gui = gui, layers = layers, tour = Tour.new(o.steps, host, o.times), next = 0, rested = 0, stays = 0, turned = 0, x = 0, y = 0 }, Stage) :: any
	local function taken()
		return layers:taken()
	end
	local function covered() -- the same, as the camera counts: from below Roblox's own bar
		local zero, out = layers.guide.AbsolutePosition, {}
		for i, b in layers:taken() do
			out[i] = { b[1] + zero.X, b[2] + zero.Y, b[3] + zero.X, b[4] + zero.Y }
		end
		for _, b in host.apart() do
			table.insert(out, { b.Min.X, b.Min.Y, b.Max.X, b.Max.Y })
		end
		return out
	end
	self.fx = Thanks.new(layers.guide, look, { play = host.play, calm = host.calm, coin = function() return if o.host and o.host.picture then host.picture("coin") else nil end })
	self.actor = Actor.new(layers.guide, figure, look, { play = host.play, calm = host.calm, weak = host.weak, page = host.page, taken = taken, soft = function() return layers:soft() end, signs = function() return layers:signs() end, player = function() return layers:player() end, tapped = function() self:again() end, fx = self.fx })
	self.walker = Walker.new(gui, figure, look, { play = host.play, calm = host.calm, root = host.root, tapped = function() self:again() end, strip = function() return self.card:strip() end, taken = covered })
	self.glow = Glow.new(layers.glow, look, { calm = host.calm })
	self.spot = if look.spotlight then Spotlight.new(layers.glow, look, { calm = host.calm, thumb = function() return layers:thumb() end, off = function() -- the arrow keeps off him and his words
		local he = self.actor
		return if he.phase == "here" and he.spot then { he.spot.figure, if he.bubble.mode ~= "shut" then he.spot.bubble else nil } else {}
	end, presses = host.presses and function()
		local out = {}
		for _, thing in host.presses() do
			table.insert(out, layers:box(thing))
		end
		return out
	end or nil }) else nil
	self.trail = Trail.new(look, { root = host.root, calm = host.calm })
	self.show = Show.new({ root = host.root, calm = host.calm })
	local function apart()
		local zero, out = layers.guide.AbsolutePosition, {}
		for i, b in host.apart() do
			out[i] = { b.Min.X - zero.X, b.Min.Y - zero.Y, b.Max.X - zero.X, b.Max.Y - zero.Y }
		end
		return out
	end
	local function room() -- the card keeps off him as well
		local out, he = layers:taken(), self.actor
		if he.phase ~= "out" and he.spot then
			table.insert(out, he.spot.figure)
		end
		return out
	end
	self.card = Goal.new(layers.card, look, { play = host.play, calm = host.calm, taken = room, apart = apart, tapped = function() self:reveal() end })
	self.doors = Doors.new(look, { play = host.play, calm = host.calm, isOpen = function(name) return self.tour:isOpen(name) end })
	self.touches = { self.actor.touch, self.actor.bubble.touch, self.walker.touch, self.walker.bubble.touch, self.card.touch }
	self.link = Run.PreRender:Connect(function(dt)
		self:frame(math.min(dt, 0.1))
	end)
	return self
end

-- ---------- what the Tour says ----------
local on = {} :: { [string]: (any, any) -> () }
local function lights(self: any, at: any, step: any) -- ONLY FOR THE CORE OF THE GAME (step.core) the screen goes grey but for that button (Spotlight). Everything else glows, and no more
	local ui = if step and step.core and at and at.ui and at.shine ~= false and at.grey ~= false and step.glow ~= false then at.shine or at.ui else nil
	if self.spot then
		self.spot.more = at and at.more
		self.spot:at(ui, if ui then `{step.id} {at.name or ui.Name}` else nil, step and step.id)
	end
end
local function goes(self: any, at: any) -- another button or place is meant than before: they do it, and he stays with them (Tour.goes). Each place counts once: who only looks about does not keep him for ever
	local name = if not at then nil elseif at.name then at.name elseif at.ui then at.ui.Name else "world"
	if name and not self.been[name] then
		self.been[name] = true
		self.tour:goes()
	end
end
local function over(self: any) -- nothing is meant any more
	self.step, self.trails, self.offered = nil, false, false
	self.glow:at(nil)
	lights(self, nil)
	self.told = nil
	self.glow:shade(false)
	self.trail:to(nil)
	self.show:stop()
end
local function said(step: any, at: any): string -- the line for the place that is meant now
	return at and at.line and (step.lines or {})[at.line] or step.say
end
function on.begin(self: any, e: any)
	local step = e.step
	over(self)
	local line = said(step, place(step))
	self.step, self.words, self.line, self.far, self.stays = step, line, line, nil, math.huge
	self.been = {}
	goes(self, place(step))
	self.goal = step.goal and { words = step.goal.words, picture = picture(self, step.goal.picture), count = step.goal.count }
	self.card:show(nil)
	lights(self, place(step), step)
	orders(self, step, Cast.kind(step, place(step)) or "actor", not e.again)
	if not e.again then
		self.host.log(step.id, "seen", 0)
	end
end
function on.help(self: any, e: any)
	local step, he = e.step, guide(self)
	if e.what == "hop" then
		self.glow:flash()
		if he then
			local stuck = self.figure.manner and self.figure.manner.stuck
			if stuck then
				he:react(stuck[1 + (e.n or 1) % #stuck])
			else
				he:hop(true)
			end
		end
	elseif e.what == "again" then
		local words, other = Tour.line(step, e.n)
		self.words = if other == 0 then self.line else words
		if he then
			he:say(self.words, (step.act or {}).stuck)
		end
		if e.n == 1 then
			self.host.log(step.id, "stuck", self.tour.spent)
		end
	elseif e.what == "trail" then
		self.trails = true
	elseif e.what == "show" then
		self.offered = true
		self.glow:flash()
		self.glow:shade(step.core == true and self.spot == nil and self.who == "actor")
	end
end
local function clear(self: any, x: number, y: number): (number?, number?) -- where his one word lies on nothing: over the thing, else higher or beside it. nil: nowhere, and it is not said
	local all, size = self.layers:taken(), self.layers.guide.AbsoluteSize
	for _, up in { 0, 50, 100, 150, 210, 280 } do
		for _, side in { 0, -150, 150, -290, 290 } do
			local cx, cy = x + side, y - up
			if cx > 116 and cx < size.X - 116 and cy > 56 and Places.free({ cx - 110, cy - 50, cx + 110, cy + 24 }, all, 2) then
				return cx, cy
			end
		end
	end
	return nil, nil
end
function on.done(self: any, e: any)
	local step, mine = e.step, e.step == self.step
	self.host.finish(step.id)
	self.host.log(step.id, "done", e.seconds)
	local thanks, he = step.thanks or {}, guide(self)
	if mine then
		over(self)
		self.stays = STAYS
		if not he then -- he was away or on his way (another page, a curtain): what is done he does not ask for again
			dismiss(self)
		end
	end
	if e.quiet then
		if mine then
			self.card:done()
		end
		self.stays = if mine then 0 else self.stays
		return
	end
	local x, y, told = self.x, self.y, false
	if not mine then
		x, y = self.layers:middle()
	elseif he and he.phase == "here" then
		told = he:cheer(thanks.words) ~= false
	end
	if mine and thanks.words and self.who == "walker" and self.walker:heard() then
		self.card:show(nil)
	elseif mine then
		self.card:done()
	end
	if step.thanks then
		if thanks.words and not told then -- he is not there to say it, or has no room for it
			local wx, wy = clear(self, x, y - 30)
			if wx and wy then
				self.fx:word(thanks.words, wx, wy)
			end
		end
		if thanks.burst ~= false then
			self.fx:burst(x, y, thanks.burst == "big")
		end
		local purse = self.layers:box(self.host.purse())
		if thanks.coins and purse then
			self.fx:coins(thanks.coins, x, y, (purse[1] + purse[3]) / 2, (purse[2] + purse[4]) / 2)
		end
	end
end
function on.stop(self: any)
	over(self)
	self.card:show(nil)
	dismiss(self)
end
function on.aside(self: any, e: any)
	self.host.log(e.step.id, "skipped", e.seconds)
	if self.spot then
		self.spot.beam:over(e.step.id)
	end
	on.stop(self)
end
on["end"] = function(self: any)
	self.stays = math.min(self.stays, STAYS)
end
function on.news(self: any, e: any)
	local news = e.news
	local at = news.at and news.at()
	self.words, self.stays = news.say, math.huge
	if Cast.kind(news, at) == "walker" then
		send(self, "walker", { say = news.say, act = news.act, picture = picture(self, news.picture), holds = picture(self, news.holds), mark = news.mark, way = at.way, at = function()
			local now = news.at()
			return now and now.world
		end })
		return
	end
	self.told = if at and at.ui then news else nil
	send(self, "actor", { say = news.say, act = news.act, picture = picture(self, news.picture), holds = picture(self, news.holds), mark = news.mark, near = function()
		local now = news.at and news.at()
		return now ~= nil and now.near == true
	end, target = news.at and function()
		local now = news.at()
		return now and self.layers:box(now.ui)
	end or nil })
end
on.over = on.stop

-- ---------- all the time ----------
local function follow(self: any, step: any, now: number) -- the place may move, open, close; help follows it
	local at = place(step)
	local who = Cast.kind(step, at)
	local line = if at then said(step, at) else self.line
	lights(self, at, step)
	goes(self, at)
	if line ~= self.line then -- another place, another line
		self.line, self.words = line, line
		local he = guide(self)
		if he and at and (who == nil or who == self.who) then -- nothing to show just now: he does not begin again with the first line
			he:say(line)
		end
	end
	if self.order and self.order.after and self.given and self.actor.nowhere then -- no room for the large one
		self.order.after()
	end
	if who and who ~= self.who and not (self.order and self.order.after) then
		self.turned += TICK
		if self.turned > CALLED then
			orders(self, step, who)
		end
	else
		self.turned = 0
	end
	self.glow:at(if step.glow == false then nil elseif at and at.shine ~= nil then (if at.shine then { ui = at.shine } else nil) else at)
	local box = at and at.ui and self.layers:box(at.ui)
	local spot = at and at.world and Ground.spot(at.world)
	local root = self.host.root()
	if box then
		self.x, self.y = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2
	elseif spot then
		local x, y, seen = self.layers:point(spot + Vector3.new(0, 3, 0))
		self.x, self.y = if seen then x else self.layers.guide.AbsoluteSize.X / 2, if seen then y else self.layers.guide.AbsoluteSize.Y * 0.36
	else
		self.x, self.y = self.layers:middle()
	end
	local walks = step.trail == true or type(step.trail) == "function" and step.trail()
	self.trail:to(if spot and (self.trails or walks) then spot else nil, at and at.way)
	if spot and root then -- whoever comes nearer needs no help
		local far = (root.Position - spot).Magnitude
		self.far = self.far or { far, now }
		if now - self.far[2] > 0.5 then
			self.nearer = if far < self.far[1] - 2 then now + 0.7 else self.nearer
			self.far = { far, now }
		end
		if now < (self.nearer or 0) then
			self.tour:warm()
		end
	end
	self.card:show(if Cast.card(self.given, self.who, self.actor.nowhere, self.who == "walker" and self.walker:heard()) and not (at and at.near) then self.goal else nil)
	self.card:offer(self.offered == true and spot ~= nil and not self.host.through())
end
local function rests(self: any, busy: boolean) -- a page is open: he waits until it is closed
	self.away = busy
	self.walker:quiet(busy)
	if busy then
		self.glow:at(nil)
		lights(self, nil)
		self.card:show(nil)
		self.trail:to(nil)
		self.show:stop()
		self.actor:leave()
	end
	if self.who == "actor" then
		self.given = false
	end
end
function Stage.frame(self: any, dt: number)
	self.next -= dt
	if self.next <= 0 then
		self.next = TICK
		local now = os.clock()
		local hears = not self.host.through() and not self.away -- (under a page he hears nothing either)
		for i, b in self.touches do -- (the first two: him and his words on the screen. A firm one is large and says his whole line anyway: NOTHING OF HIM TAKES A FINGER, neither from a button he comes to stand on nor from the camera)
			b.Visible = hears and not (self.look.firm and i <= 2)
		end
		local thumb = if hears and not self.look.firm then self.layers:soft()[1] else nil
		for _, b in (if thumb then { self.actor.touch, self.actor.bubble.touch } else {}) :: { any } do -- HE NEVER TAKES THE THUMB THAT WALKS: what of him lies in its room is painted on the glass
			b.Visible = not self.layers:lies(b, thumb)
		end
		if not self.paused then
			for _, e in self.tour:tick(now) do
				on[e.kind](self, e)
			end
		end
		self.rested = if self.paused or self.tour.resting then self.rested + TICK else 0
		local busy = self.rested > CALLED or self.paused == true
		if busy ~= (self.away == true) then
			rests(self, busy)
		end
		if self.step and not busy then
			follow(self, self.step, now)
		elseif self.told and not busy then -- news at a button: that one is lit as long as he speaks of it
			self.glow:at(self.told.at())
		elseif not self.step and (self.idle or self.idles) then
			self.idles = self.idle ~= nil
			self.glow:at(if self.idle and not busy then self.idle() else nil)
		end
		self.stays -= TICK
		if self.stays <= 0 and self.who and not self.step then
			dismiss(self)
		end
		if self.who and not self.given and not busy and self[if self.who == "actor" then "walker" else "actor"]:gone() then
			self.given = true
			if self.step and not self.order.after and self.words then -- the page has changed since the order was written: the line that belongs to this one
				self.order.say = self.words
			end
			self[self.who]:ask(self.order)
		end
	end
	self.show:step(dt)
	for _, part in { self.actor, self.walker, self.glow, self.trail, self.card, self.doors, self.fx } do
		part:step(dt)
	end
	if self.spot then
		self.spot:step(dt, not self.paused and not self.away and not self.host.through() and not self.host.bare())
	end
end

-- ---------- what the game says ----------
function Stage.door(self: any, name: string, button: GuiObject)
	self.doors:add(name, button)
end
function Stage.news(self: any, news: any): boolean
	if not self.tour:news(news, os.clock()) then
		return false
	end
	on.news(self, { news = news })
	return true
end
function Stage.hush(self: any): boolean
	if not self.tour:hush(os.clock()) then
		return false
	elseif self.step then
		on.stop(self)
	end
	return true
end
function Stage.moment(self: any, motion: string, words: string?): boolean -- false: he is not there
	local he = guide(self)
	if he and motion == "flat" and self.who == "walker" then
		self.walker:flat()
	elseif he and words then
		he:say(words, motion)
	elseif he then
		he:react(if motion == "flat" then "shock" else motion)
	end
	return he ~= nil
end
function Stage.warm(self: any)
	self.tour:warm()
end
function Stage.again(self: any)
	local he = guide(self)
	if he then
		he:say(self.words)
		self.glow:flash()
	end
end
function Stage.reveal(self: any) -- a tap on the card: the camera looks there; can it not, the prints light the way
	local at = place(self.step)
	local spot = at and at.world and Ground.spot(at.world)
	if spot then
		self.trails = true
		self.show:go(spot, function()
			if self.step then
				self:again()
			end
		end)
	else
		self:again()
	end
end
function Stage.pause(self: any, yes: boolean)
	self.paused, self.next = yes, 0
	if yes then
		self.walker:leave()
		self.given = false
	end
end
function Stage.destroy(self: any)
	self.link:Disconnect()
	self.show:stop()
	self.fx:clear()
	if self.spot then
		self.spot:destroy()
	end
	for _, part in { self.actor, self.walker, self.glow, self.trail, self.card, self.layers } do
		part:destroy()
	end
end
return Stage
