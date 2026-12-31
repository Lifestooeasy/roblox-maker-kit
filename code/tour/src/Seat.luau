--!strict
-- Seat.luau: where Actor stands, and when he has to move. Part of Actor: `self` is the actor.
--   Seat.height(self, how) -> pixels     how: "large" "speaks" "waits" "cheers" (small, but with words)      Seat.search(self, how, stay?) -> spot?     Places.find with all that he knows      Seat.settle(self, spot)     his words where they belong, his eyes on the thing
--   Seat.turned(self)     a new page lies under him: he is gone at once      Seat.check(self)     five times a second: is there a place now, is it still free, is the thing still where it was? If not he jumps to a new one, or goes
local Places = require("./Places")
local WIDE = 0.78 -- of his height: what of his box he really fills, when the figure does not say (`wide`)
local Seat = {}

function Seat.corner(self: any): any -- he speaks of a button and has a corner of his own: { side, high }, else nil
	local corner, task = self.look.corner, self.task
	return if corner and task and not task.big and not (task.near and task.near()) and task.target then corner else nil
end
function Seat.height(self: any, how: string): number -- how: "large" "speaks" "waits"
	local look, corner = self.look, how ~= "large" and Seat.corner(self)
	local tall, share = self.view.AbsoluteSize.Y, look[how] or look.waits
	if corner then
		return math.floor(tall * corner.high) -- the same while he speaks and while he waits: nothing jumps
	end
	local high = math.min(tall * share, look.most * share / look.speaks)
	return math.floor(if tall >= 600 then math.min(high * look.desk, tall * look.tallest * share / look.speaks) else high)
end
-- Where the arrow stands beside the button that is meant (Spotlight, Beam.side): over it, under it if there is no room
function Seat.arrow(box: { number }, h: number): { number }
	local long, x = math.clamp(math.floor(h * 0.2), 72, 124) + 26, (box[1] + box[3]) / 2
	return if box[2] - long >= 0 then { x - long * 0.4, box[2] - long, x + long * 0.4, box[2] } else { x - long * 0.4, box[4], x + long * 0.4, box[4] + long }
end
-- Which corner: his own, but the other one if he would stand on the button or on the arrow, as with a large button at the lower right (he hid the arrow)
function Seat.side(side: string, box: { number }?, w: number, h: number, high: number): string
	if not box then
		return side
	end
	local function on(where: string): boolean
		local x, half = if where == "right" then w - high * 0.5 - 8 else high * 0.5 + 8, high * WIDE / 2
		for _, b in { box, Seat.arrow(box, h) } do
			if b[1] < x + half and b[3] > x - half and b[2] < h - 6 and b[4] > h - 6 - high then
				return true
			end
		end
		return false
	end
	local other = if side == "right" then "left" else "right"
	return if on(side) and not on(other) then other else side
end
Seat.UNMET = 1.6 -- seconds he waits for a button that is meant and not on the screen yet
function Seat.awaits(self: any): boolean
	local task = self.task
	return not task.big and (self.unmet or 0) < Seat.UNMET and task.meant ~= nil and task.meant() == true
end
function Seat.search(self: any, how: string, stay: { number }?): any
	local task, size, high = self.task, self.view.AbsoluteSize, Seat.height(self, how)
	local bw, bh = 10, 10
	if how ~= "waits" or self.look.firm then
		bw, bh = self.bubble:measure(self.words, task.picture)
	elseif task.goal then
		bw, bh = self.bubble:small(task.goal)
	end
	local home, target = self.look.home, task.target and how ~= "large" and task.target() or nil
	local all = self.o.taken() -- also under the grey: every button there can be pressed
	self.taken = all
	local large = how == "large" or size.Y >= 600
	local me, shown = nil :: { number }?, false
	if self.o.player then
		me, shown = self.o.player()
	end
	me = if large or shown then me else nil
	local beside = nil :: { number }?
	if me and shown and how ~= "large" then -- the page shows the one who plays: he stands at their left, on their ground, whatever button he speaks of (that one glows)
		beside, target = { me[1] - high / 2 - Places.EDGE - 1, math.min(size.Y - 6, me[4] + high * 0.12) }, nil
	end
	local corner, free = if beside then nil else Seat.corner(self), nil :: any
	if corner and how ~= "large" then
		beside = { if Seat.side(corner.side, target, size.X, size.Y, high) == "right" then size.X - high * 0.5 - 8 else high * 0.5 + 8, size.Y - 6 }
		if target and self.look.spotlight then -- neither he nor his words lie on the arrow, as long as there is room elsewhere
			free = table.clone(all)
			table.insert(free, Seat.arrow(target, size.Y))
		end
		target = nil
	end
	local reach = if self.look.firm and target then self.look.reach * size.Y else nil
	local soft = if how == "large" then {} else self.o.soft()
	local function place(within: number?): any
		return Places.find({ w = size.X, h = size.Y, figure = { high * (self.figure.wide or WIDE), high }, bubble = { bw, bh }, gap = self.bubble:gap(), target = target, reach = within, taken = self.taken, soft = soft, signs = if self.o.signs then self.o.signs() else nil, stay = stay,
			home = if beside then beside elseif home then { home.X.Scale * size.X + home.X.Offset, home.Y.Scale * size.Y + home.Y.Offset } else { if how == "large" then size.X * 0.32 else high * 0.6 + 8, size.Y - 6 } })
	end
	local function find(): any
		return reach and not stay and place(reach) or place()
	end
	if free then
		self.taken = free
		local spot = find()
		self.taken = all
		if spot then
			return spot
		end
	end
	if not me then
		return find()
	end
	self.taken = table.clone(all) -- large, he covers neither the one who plays nor their head
	table.insert(self.taken, me)
	local spot = find()
	self.beside = spot ~= nil or stay ~= nil and self.beside -- false: there was no room beside them
	if not spot and how ~= "large" and not stay then -- there is no room beside them: as on a phone. (Not for the place he has: he would stay on them)
		self.taken = all
		spot = find()
	end
	return spot
end
function Seat.settle(self: any, spot: any) -- his words where they belong
	self.spot = spot
	self.bubble:place(spot.bubble, spot.side, spot.x)
	self.sprite:face(spot.looks)
end
function Seat.still(self: any, box: any): boolean -- the thing does not move just now
	local last = self.seen
	self.seen = box
	return last ~= nil and box ~= nil and math.abs(last[1] - box[1]) + math.abs(last[2] - box[2]) + math.abs(last[3] - box[3]) + math.abs(last[4] - box[4]) < 3 or last == nil and box == nil
end
Seat.SETTLES = 1 -- seconds, at the most, that he waits for a page that still slides in
local function keeps(self: any): { any } -- what he keeps off while he stands there: everything that is needed, and at the side of the one who plays also them
	local all, me, shown = self.o.taken(), nil :: any, false
	if self.o.player then
		me, shown = self.o.player()
	end
	if me and shown and self.beside then
		all = table.clone(all)
		table.insert(all, me)
	end
	return all
end
function Seat.settled(self: any): boolean -- everything on the screen lies where it lay 0.2 s ago, the one who plays as well: else what still slides in would come to lie under him
	local sum = 0
	self.beside = true
	for _, o in keeps(self) do
		sum += o[1] + 1.7 * o[2] + 0.3 * (o[3] + o[4]) + 1000
	end
	local last = self.page
	self.page, self.slid = sum, (self.slid or 0) + 0.2
	return last ~= nil and math.abs(last - sum) < 3 or self.slid > Seat.SETTLES
end
Seat.TURNS = 1.2 -- seconds after a page has changed in which what comes in with it may still arrive under him
function Seat.turned(self: any): boolean -- another page lies where he stands: he is gone with the old one, at once
	local page, alone = nil :: any, nil :: any
	if self.o.page then
		page, alone = self.o.page()
	end
	if alone then -- a page with a show of its own: not one frame of him before it
		self.lies = page
		return self.phase ~= "out"
	end
	if page ~= self.lies then
		self.lies, self.turns = page, self.t0 + Seat.TURNS
	end
	if self.t0 > (self.turns or 0) or self.phase == "out" or not self.spot then
		return false
	end
	local wide, high = self.high * (self.figure.wide or WIDE) / 2, self.high
	return not Places.free({ self.x - wide, self.y - high, self.x + wide, self.y }, self.o.taken(), 0)
end
function Seat.check(self: any)
	local task = self.task
	if not task or self.cheers or self.phase ~= "out" and self.phase ~= "here" then
		return
	end
	local target = task.target and task.target()
	local quiet = Seat.still(self, target)
	if target then
		self.unmet = 0
	elseif Seat.awaits(self) then
		self.unmet += 0.2
		if self.phase == "here" and self.spot and not Places.free(self.spot.figure, self.o.taken(), 1) then -- a window opened over what he waits at: he does not stand on it
			self:leave(true)
		end
		return
	end
	if self.phase == "out" then
		if not Seat.settled(self) then
			return
		end
		self.how = if self.task.big and self.unsaid then "large" else "speaks"
		local spot = quiet and Seat.search(self, self.how)
		if quiet and not spot and self.how == "large" then -- no room for that: as always
			self.how = "speaks"
			spot = Seat.search(self, "speaks")
		end
		if quiet then
			self.nowhere = not spot
		end
		if spot then
			self.x, self.y, self.nowhere, self.page, self.slid = spot.x, spot.y, false, nil, 0
			self.high = Seat.height(self, self.how) * spot.scale
			self.sprite:hold(nil)
			self.sprite:play("cheer")
			Seat.settle(self, spot)
			self.aimed = target
			self.phase, self.t = "in", 0
			self.o.play("hop")
		end
		return
	end
	if not quiet then
		return
	end
	self.taken = keeps(self)
	local a, spot = self.aimed, self.spot
	local moved = not Seat.corner(self) and ((a == nil) ~= (target == nil)) or not Seat.corner(self) and a and target and math.abs(a[1] - target[1]) + math.abs(a[2] - target[2]) + math.abs(a[3] - target[3]) + math.abs(a[4] - target[4]) > 24
	if moved or not Places.free(spot.figure, self.taken, 1) or self.bubble.mode ~= "shut" and not Places.free(spot.bubble, self.taken, 1) then
		self.aimed = target
		local speaking = self.unsaid or self.bubble.mode == "open"
		if self.how == "large" then
			self:leave(true) -- something was opened under him: he makes room at once, and is back at his usual size if he still has to be there
			return
		end
		self.how = if speaking then "speaks" else "waits"
		local new = Seat.search(self, self.how)
		if new then
			self.known, self.unsaid = speaking and not self.unsaid, speaking
			self:jump(new)
		else
			self:leave(true)
			self.nowhere = true
		end
	elseif self.how == "waits" and task.goal and not self.look.firm then
		local w, h = self.bubble:tag(task.goal)
		if math.abs(w - (spot.bubble[3] - spot.bubble[1])) > 2 or h ~= spot.bubble[4] - spot.bubble[2] then
			local new = Seat.search(self, "waits", { self.x, self.y })
			if new then
				Seat.settle(self, new)
			end
		end
	end
end
return Seat
