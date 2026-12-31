--!strict
-- Actor.luau: he on the screen. He pops up beside the thing he speaks of, never on anything that is needed, says his line, looks at the thing and waits there, small, with the goal on a tag at his side; for the next thing he jumps over in one arc.
--   local actor = Actor.new(view, figure, look, o)     view: a Frame over the whole screen
--     o = { play = (sound, pitch?) -> (), calm = () -> boolean, taken = () -> { box }, soft = () -> { box }, tapped = () -> (), fx = Thanks }     boxes in pixels of the view
--     actor:ask({ say, goal?, target = () -> box?, meant? = () -> boolean, act?, holds?, picture?, big?, mark?, after? })     what he is here for from now on. He comes by himself, from wherever he is
--       meant: there is a thing, but it may not be on the screen yet: he waits a moment for it (Seat.UNMET) instead of going somewhere else first
--       big: seconds: first he stands there LARGE and says it, then he jumps to his place beside the thing, or after() is called instead (then he goes into the world)
--     actor:say(words, motion?)     another line at the same place       actor:hop(strong?)       actor:cheer(words?, motion?)     it is done       actor:react(motion)     something happened: he takes part for a second       actor:leave()       actor:gone() -> boolean
--     actor:step(dt)      every frame       actor.nowhere: there is no room for him: whoever leads shows the card (Goal) instead
-- PHASES: "out", "in" (Motion.come), "here", "leap" (Motion.leap), "go" (Motion.go). Five times a second he looks whether his place is still free and the thing still there; if not he jumps to a new place.
local Sprite, Bubble, Seat, Motion, Look = require("./Sprite"), require("./Bubble"), require("./Seat"), require("./Motion"), require("./Look")
local READ = { 1.3, 0.035 } -- seconds the words stay after the last letter: always, and for each letter
local LEAST = 3 -- seconds, at the least, before his line turns into the short goal at his side
local FIDGET = { 4, 7 } -- seconds between two small things he does while he waits
local TIRED = 24 -- then he sits down
local Actor = {}
Actor.__index = Actor

function Actor.new(view: any, figure: any, look: any, o: any): any
	local self = setmetatable({
		view = view, look = look, o = o, figure = figure, phase = "out", t = 0, x = 0, y = 0, high = 0, checks = 0, t0 = 0, nowhere = false, waited = 0, fidgets = 5, how = "speaks", read = 0, mood = nil :: string?,
	}, Actor) :: any
	local sprite = Sprite.new(view, figure, look)
	sprite.root.Visible, sprite.root.ZIndex = false, 10
	self.sprite = sprite
	local touch = Look.make("TextButton", { Name = "Tap", Text = "", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.62, 0.86), ZIndex = 15, Selectable = false, Parent = sprite.root })
	local function tapped()
		if self.phase == "here" and not self.bubble.talking then
			sprite:kick(3.5)
			o.play("tap")
			o.tapped()
		end
	end
	self.touch, self.link = touch, touch.Activated:Connect(tapped)
	self.bubble = Bubble.new(view, look, { play = o.play, tapped = tapped, large = true, name = if look.name then figure.name else nil })
	return self
end

local function begins(self: any, phase: string)
	self.phase, self.t = phase, 0
end
local function speaks(self: any, known: boolean?) -- known: it was said a moment ago, all of it stands there at once
	self.unsaid, self.waited = false, 0
	self.bubble:say(self.words, self.task.picture)
	Seat.settle(self, self.spot)
	self.sprite:play(self.mood or (self.task.act or {}).say or "talk", true)
	self.read = if self.how == "large" then self.task.big elseif known then math.max(READ[1], self.read) else math.max(READ[1] + READ[2] * #self.words, if self.task.goal then LEAST else 0)
	if known then
		self.bubble.shown = self.bubble.letters
	end
end
local function waits(self: any) -- the words were said: smaller, the goal at his side, looking at the thing
	local task, act = self.task, self.task.act or {}
	if self.look.firm then -- his words stay as they are
		self.how, self.mood = "waits", nil
		self.sprite:hold(task.holds)
		self.sprite:play(act.wait or (if task.holds then "sign" elseif task.target and task.target() then "look" else "idle"))
		return
	end
	local was, now = Seat.height(self, self.how) * self.spot.scale, Seat.height(self, "waits")
	local nearer = (was - now) / 2 * (self.figure.wide or 0.78) * (if self.spot.looks == "right" then 1 else -1)
	local beside = self.o.player ~= nil and select(2, self.o.player()) == true -- at the side of the one who plays he keeps his place: a step nearer each time he has spoken, and in the end he stood on them
	local spot = task.target and not beside and Seat.search(self, "waits", { self.x + nearer, self.y }) or Seat.search(self, "waits", { self.x, self.y })
	self.how, self.mood = "waits", nil
	self.sprite:hold(task.holds)
	self.sprite:play(act.wait or (if task.holds then "sign" elseif task.target and task.target() then "look" else "idle"))
	if not spot then
		self.bubble:hide()
		spot = Seat.search(self, "waits")
		if spot then
			self:jump(spot)
		end
		return
	end
	self.x = spot.x
	if task.goal then
		self.bubble:tag(task.goal)
	else
		self.bubble:hide()
	end
	Seat.settle(self, spot)
end
function Actor.jump(self: any, spot: any)
	local from = Vector2.new(self.x, self.y)
	self.from, self.spot = from, spot
	self.arc = math.max(46, (Vector2.new(spot.x, spot.y) - from).Magnitude * 0.26)
	self.bubble:hide()
	self.sprite:face(if spot.x >= from.X then "right" else "left")
	self.sprite:play("run")
	self.o.play("hop")
	begins(self, "leap")
end

-- ---------- what he is told ----------
function Actor.ask(self: any, task: any)
	self.task, self.words, self.mood, self.unsaid, self.known, self.seen, self.checks, self.aside, self.unmet = task, task.say, nil, true, false, nil, 0, nil, 0
	self.sign = task.mark
	self.cheers = false -- he is glad no longer: from now on he looks for his place again, also when what he means is not there yet
	if self.phase == "here" then
		self.aimed = task.target and task.target()
		self.seen = self.aimed
		self.how = if task.big then "large" else "speaks"
		if not self.aimed and Seat.awaits(self) then
			self.pause, self.how = Seat.UNMET, "waits"
			self.bubble:hide()
			return
		end
		local new = Seat.search(self, self.how)
		if not new and task.big then
			self.how = "speaks"
			new = Seat.search(self, "speaks")
		end
		self.sprite:hold(nil)
		if new then
			self:jump(new)
		else
			self:leave(true)
			self.nowhere = true
		end
	end
end
function Actor.say(self: any, words: string, motion: string?)
	if self.look.firm and self.phase == "here" and self.bubble.mode == "open" and self.bubble.said == words and not self.unsaid then -- it stands there already: he hops, and nobody has to wait for the letters again
		self:hop(true)
		return
	end
	self.words, self.mood, self.unsaid, self.known, self.aside = words, motion, true, false, nil
	if self.phase == "here" and self.task then
		self.how = "speaks"
		local spot = Seat.search(self, "speaks", { self.x, self.y }) or Seat.search(self, "speaks")
		if not spot then
			self.unsaid, self.how = false, "waits" -- no room for a line: a hop says it too
			self:hop(true)
		elseif math.abs(spot.x - self.x) + math.abs(spot.y - self.y) < 2 then
			self.spot = spot
			speaks(self)
			self.o.play("hop")
			self.sprite:kick(-2.5)
		else
			self:jump(spot)
		end
	end
end
function Actor.hop(self: any, strong: boolean?)
	if self.phase == "here" and not self.hopping then
		self.hopping = { t = 0, high = if strong then 0.34 else 0.2, twice = strong }
		self.o.play("hop")
	end
end
function Actor.cheer(self: any, words: string?, motion: string?): boolean
	if self.phase == "here" and self.task then
		self.sprite:hold(nil)
		self.sprite:play(motion or (self.task.act or {}).done or "cheer", true)
		self.sprite:kick(-3)
		self.cheers = true
		if words then
			self.words = words
			local spot = Seat.search(self, "speaks", { self.x, self.y })
			local how = if spot then "speaks" else "cheers"
			spot = spot or Seat.search(self, how, { self.x, self.y })
			if spot then
				self.bubble:say(words)
				self.spot, self.how = spot, how
				self.bubble:place(spot.bubble, spot.side, spot.x)
				self.read = 9
				return true
			end
		end
		self.bubble:hide()
	end
	return false -- there is no room for his words: somebody else says them (Stage)
end
function Actor.react(self: any, motion: string)
	if self.phase == "here" and self.how == "waits" then
		self.aside = { t = 1.2, back = if self.aside then self.aside.back else self.sprite.asked }
		self.sprite:play(motion, true)
		self.sprite:kick(-3)
	end
end
function Actor.leave(self: any, keeps: boolean?)
	if not keeps then
		self.task = nil
	end
	self.nowhere, self.cheers, self.hopping = false, false, nil
	self.bubble:hide()
	if self.phase ~= "out" and self.phase ~= "go" then
		begins(self, "go")
		self.o.play("leave")
	end
end
function Actor.vanish(self: any) -- another page is where he stood: no farewell, he comes again beside what he means now
	self.nowhere, self.cheers, self.hopping = false, false, nil
	self.bubble:hide()
	self.sprite:hold(nil)
	self.sprite:mark(nil)
	self.sprite.root.Visible, self.sprite.flat, self.sprite.up = false, 0, 0
	begins(self, "out")
	self.page, self.slid, self.unsaid, self.checks = nil, 0, self.task ~= nil, 0.7 -- by then it is known whether the new page was all he wanted
end
function Actor.gone(self: any): boolean
	return self.phase == "out"
end

-- ---------- every frame ----------
local function lands(self: any, hard: number)
	begins(self, "here")
	self.x, self.y = self.spot.x, self.spot.y
	self.sprite.flat, self.sprite.lean, self.sprite.up = 0, 0, 0
	self.sprite:kick(hard)
	self.o.play("land")
	self.o.fx:puff(self.x, self.y, self.high * 0.7)
	self.sprite:face(self.spot.looks)
	self.cheers = false
	if self.unsaid then
		self.sprite:play("idle")
		self.pause = if self.sign and not self.known then 0.5 else 0.05 -- first he is there, then he speaks
		self.sprite:mark(if self.known then nil else self.sign)
	else
		waits(self)
	end
end
local function lives(self: any, dt: number) -- while he waits he does not stand like a picture
	self.waited += dt
	self.fidgets -= dt
	local act = self.task.act or {}
	if self.fidgets <= 0 then
		self.fidgets = FIDGET[1] + math.random() * (FIDGET[2] - FIDGET[1])
		if self.sprite.asked == "idle" and not self.aside then
			self:hop()
		elseif self.waited > TIRED and not self.task.holds then
			self.sprite:play("sit")
		else -- a look at the one who plays, then at the thing again
			self.aside = { t = 1.1, back = act.wait or self.sprite.asked }
			self.sprite:play("idle")
		end
	end
	if self.aside then
		self.aside.t -= dt
		if self.aside.t <= 0 then
			self.sprite:play(self.aside.back)
			self.sprite:kick(1.5)
			self.aside = nil
		end
	end
end
function Actor.step(self: any, dt: number)
	local calm = self.o.calm()
	self.t += dt
	self.t0 += dt
	self.checks -= dt
	if Seat.turned(self) then -- asked in every frame: another page is there at once
		self:vanish()
	elseif self.checks <= 0 then
		self.checks = 0.2
		Seat.check(self)
	end
	local sprite, phase = self.sprite, self.phase
	sprite.root.Visible = phase ~= "out"
	if phase == "out" then
		sprite:rests(dt)
		return
	elseif not sprite:ready(dt) and phase == "in" then -- he is being made: he comes when he is there
		sprite.root.Visible, self.t = false, 0
		return
	end
	sprite.mouth = self.bubble:mouth()
	local size, up, done = 1, 0, false
	if phase == "in" then
		local own = self.sprite.figure.manner and self.sprite.figure.manner.come
		if own then
			sprite:play(own)
		end
		size, up, sprite.flat, done = Motion.come(if calm then 9 else self.t, own)
		sprite.up = up
		if done then
			lands(self, 5)
		end
	elseif phase == "leap" then
		local along, high, flat, turn, down = Motion.leap(if calm then 9 else self.t)
		self.x, self.y = self.from.X + (self.spot.x - self.from.X) * along, self.from.Y + (self.spot.y - self.from.Y) * along - self.arc * high
		sprite.flat, sprite.lean = flat, turn * 14 * (if self.spot.x >= self.from.X then 1 else -1)
		if down then
			lands(self, 5.5)
		end
	elseif phase == "go" then
		local own = self.sprite.figure.manner and self.sprite.figure.manner.go
		if own then
			sprite:play(own)
		end
		size, up, sprite.flat, done = Motion.go(if calm then 9 else self.t, own)
		sprite.up = up
		if done then
			sprite.root.Visible, sprite.flat, sprite.up = false, 0, 0
			sprite:hold(nil)
			sprite:mark(nil)
			begins(self, "out")
			self.checks = 0
			return
		end
	elseif self.task then
		if self.unsaid then
			self.pause = (self.pause or 0) - dt
			if self.pause <= 0 then
				sprite:mark(nil)
				self.sign = nil
				speaks(self, self.known)
				self.known = false
			end
		elseif self.bubble.mode == "open" and not self.bubble.talking and not (self.look.firm and self.how == "waits") then
			if not self.cheers then
				sprite:play("idle")
			end
			self.read -= dt
			if self.read <= 0 and self.how == "large" then
				self.how = "speaks"
				local after = self.task.after
				local spot = not after and Seat.search(self, "speaks")
				if after then
					after()
				elseif spot then
					self.unsaid, self.known = true, true
					self:jump(spot)
				else
					waits(self)
				end
			elseif self.read <= 0 then
				waits(self)
			end
		elseif self.how == "waits" and not self.cheers then
			lives(self, dt)
		end
		sprite.up = Motion.hops(self, dt, 0.3)
		if self.look.firm and self.task and self.task.target and not self.cheers and self.spot and self.how == "waits" then -- all of him says where: he leans to it, again and again (after a large word he may have gone into the world: no task)
			sprite.lean = (if self.spot.looks == "right" then 1 else -1) * (if calm or self.o.weak() then 6 else 5 + 5 * math.max(0, math.sin(self.t * 4)))
		else
			sprite.lean = 0
		end
	end
	local want = Seat.height(self, self.how) * (if self.spot then self.spot.scale else 1)
	self.high += (want - self.high) * math.min(1, dt * 11)
	sprite.root.Size, sprite.root.Position = UDim2.fromOffset(self.high * size, self.high * size), UDim2.fromOffset(self.x, self.y)
	sprite:step(dt, calm or self.how == "waits" and self.o.weak())
	self.bubble:step(dt, calm)
end
function Actor.destroy(self: any)
	self.link:Disconnect()
	self.bubble:destroy()
	self.sprite:destroy()
end
return Actor
