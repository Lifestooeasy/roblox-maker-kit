--!strict
-- Lead.luau: how Walker runs ahead of the one who plays, stops, looks back and stands beside the thing. Part of Walker: `self` is the walker.
--   Lead.leads(self, dt, root)     a frame of it: Way's brain says what he does, here he does it       Lead.speaks(self, dt) -> boolean     his words; true: he stands still for them
--   Lead.goal(self) -> where he wants to stand, the thing itself      Lead.first(self, root) -> where one sees him at once: a little ahead of the one who plays, or beside the thing itself where a button or the edge of the picture is in the way      Lead.taken(self) -> { box }      Lead.eye() -> where the camera looks to, and its right, both level
local Way, Ground, Places = require("./Way"), require("./Ground"), require("./Places")
local SPEED, FASTER = 20, 1.25 -- studs a second at least; so much faster than the one who plays
local BESIDE = 3.4 -- studs from the edge of the thing
local LOOKS = 0.2 -- seconds between two looks at what the buttons cover
local FAR = 60 -- studs: from there on he does not run back to the one who plays, he pops up beside them
local Lead = {}

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end
local function unit(v: Vector3, other: Vector3): Vector3
	return if v.Magnitude > 0.01 then v.Unit else other
end
function Lead.eye(): (Vector3, Vector3) -- where the camera looks to, and its right, both level
	local frame = workspace.CurrentCamera.CFrame
	return unit(flat(frame.LookVector), Vector3.zAxis), unit(flat(frame.RightVector), Vector3.xAxis)
end
local function seen(self: any, at: Vector3): boolean -- is he in the picture there, all of him; a small body: its feet too
	local camera = workspace.CurrentCamera
	local p, size = camera:WorldToViewportPoint(at + Vector3.new(0, 0.47 * self.tall, 0)), camera.ViewportSize
	if self.sprite.figure.body and camera:WorldToViewportPoint(at).Y > size.Y * 0.97 then
		return false
	end
	return p.Z > 0 and p.X > size.X * 0.08 and p.X < size.X * 0.92 and p.Y > size.Y * 0.1 and p.Y < size.Y * 0.95
end
function Lead.taken(self: any): { { number } }
	local now = os.clock()
	if self.o.taken and now - (self.looked or -9) > LOOKS then
		self.looked, self.covered = now, self.o.taken()
	end
	return self.covered or {}
end
local function clear(self: any, at: Vector3): boolean -- no button lies where one would see him there
	local camera = workspace.CurrentCamera
	local foot = camera:WorldToScreenPoint(at)
	local head = camera:WorldToScreenPoint(at + Vector3.new(0, self.tall, 0))
	local half = math.max(0, foot.Y - head.Y) * self.half
	return Places.free({ foot.X - half, head.Y, foot.X + half, foot.Y }, Lead.taken(self), 0)
end
function Lead.goal(self: any): (Vector3?, Vector3?) -- where he wants to stand, and the thing itself
	local task = self.task
	local world = task.at()
	local spot, half = Ground.spot(world)
	if not spot then
		return nil, nil
	elseif task.stand == "on" then
		return spot, spot
	end
	if not self.side then -- to its left or right as one looks now, on the side from which he comes; it stays when the camera turns
		local _, right = Lead.eye()
		self.side = if (self.at - spot):Dot(right) >= 0 then right else -right
		if not clear(self, spot + self.side * (half + BESIDE)) and clear(self, spot - self.side * (half + BESIDE)) then
			self.side = -self.side
		end
	end
	return spot + self.side * (half + BESIDE), spot
end
local function lay(self: any, root: BasePart, to: Vector3) -- the line to it
	local task = self.task
	if task.way and #task.way > 0 then
		local points = table.clone(task.way)
		table.insert(points, to)
		self.way, self.s = Way.join(points, self.at)
	else
		self.way, self.s = Way.new({ self.at, to }), 0
	end
	self.end_ = to
end
local function faces(self: any, toward: Vector3)
	self.toward = toward -- a body turns all the way, a picture only to the left or right
	local _, right = Lead.eye()
	local d = flat(toward - self.at):Dot(right)
	if math.abs(d) > 0.4 then
		self.sprite:face(if d > 0 then "right" else "left")
	end
end
local SPOTS = { { 8, 3.5 }, { 8, -3.5 }, { 7, 6.5 }, { 7, -6.5 }, { 12, 5 }, { 12, -5 }, { 4, 6 }, { 4, -6 } } -- studs ahead of them and to their right: where he comes, the best one first
local function before(root: BasePart, spot: { number }): Vector3
	local ahead, right = Lead.eye()
	return root.Position - Vector3.new(0, 2.8, 0) + ahead * spot[1] + right * spot[2]
end
function Lead.first(self: any, root: BasePart): Vector3 -- beside them, that they see who speaks; only if a button lies everywhere there, at the thing itself
	for _, spot in SPOTS do
		local at = before(root, spot)
		if seen(self, at) and clear(self, at) then
			return at
		end
	end
	local to = Lead.goal(self)
	return if to and seen(self, to) then to else before(root, SPOTS[1])
end
function Lead.onward(self: any, points: { Vector3 }, first: any, from: Vector3): any -- a small body that comes at `first`, under the edge of the picture: a little further on along the same line, where all of him is seen
	if not first or not self.sprite.figure.body or seen(self, first) then
		return first
	end
	local way = Way.new(points)
	local s = way:near(from)
	for more = 8, 20, 2 do
		local at = way:at(math.min(way.long, s + more))
		if seen(self, Vector3.new(at.X, first.Y, at.Z)) then
			return Vector3.new(at.X, first.Y, at.Z)
		end
	end
	return first
end
local function runs(self: any, dt: number, root: BasePart, point: Vector3, speed: number): boolean -- towards a point; true: he is there
	local d = flat(point - self.at)
	local step = math.min(d.Magnitude, speed * dt)
	if d.Magnitude > 0.05 then
		faces(self, point)
		self.at += d.Unit * step
	end
	return d.Magnitude - step < 0.1
end
function Lead.leads(self: any, dt: number, root: BasePart)
	local task, act = self.task, self.task.act or {}
	local to, thing = Lead.goal(self)
	if not to or not thing then -- it is not there just now
		self.sprite:play("idle")
		return
	end
	if not self.way or (to - self.end_).Magnitude > 2 and not task.chase then
		lay(self, root, to)
	end
	local me = root.Position
	local gap, speed = flat(me - self.at).Magnitude, math.max(SPEED, flat(root.AssemblyLinearVelocity).Magnitude * FASTER)
	if task.chase then
		if (thing - self.at).Magnitude > FAR * 1.5 then -- too far to run after: he is there at once
			self:appears(to)
		elseif runs(self, dt, root, to, SPEED * 1.6) then
			self.sprite:play(act.wait or "look")
			faces(self, thing)
		else
			self.sprite:play(act.run or "run")
		end
		return
	end
	local pace = flat(root.AssemblyLinearVelocity).Magnitude
	if pace > 6 and gap > Way.AHEAD * (if task.close then 0.45 else Way.CLOSE) then -- far enough ahead: at their pace, not on and on
		speed = pace
	end
	local further = self.way:at(math.min(self.way.long, self.s + 2.5))
	local mode = self.brain:step(dt, gap, self.way.long - self.s, flat(me - thing).Magnitude, { here = seen(self, self.at), next = seen(self, Vector3.new(further.X, self.at.Y, further.Z)) })
	local new = mode ~= self.mode
	self.mode = mode
	self.still = if new then 0 else self.still + dt
	if mode == "run" then
		if new then
			lay(self, root, to)
		end
		self.sprite:hold(nil)
		self.sprite:play(act.run or "run")
		self.s = math.min(self.way.long, self.s + speed * dt)
		local next_ = self.way:at(self.s)
		faces(self, next_)
		self.at = Vector3.new(next_.X, self.at.Y, next_.Z)
	elseif mode == "with" then -- he comes along
		if gap > FAR or gap > 9 and not seen(self, self.at) or task.way and gap > 14 then
			self:appears(if task.way then self.way:at(math.min(self.way.long, self.way:near(me) + 7)) else Lead.first(self, root))
			self.words, self.unsaid = task.say, true
		elseif gap > 9 then
			runs(self, dt, root, me, speed)
			self.sprite:play(act.run or "run")
		else
			faces(self, thing)
			self.sprite:play("look")
		end
	elseif mode == "wait" then -- he stops, turns round, waves
		if new then
			self.sprite:kick(3)
		end
		faces(self, me)
		self.sprite:play(if self.still % 5 < 2.2 then "wave" else act.stuck or "idle")
	else -- he is there
		if new then
			self.sprite:kick(4)
			self.sprite:hold(task.holds)
			self.fidgets = 1.2
		end
		faces(self, if task.stand == "on" then me else thing)
		self.sprite:play(act.wait or (if task.holds then "sign" elseif task.stand == "on" then "wave" else "look"))
		self.fidgets -= dt
		if self.fidgets <= 0 then
			self.fidgets = 2.6 + math.random() * 1.2
			self:hop(math.random() < 0.3)
		end
	end
end
function Lead.speaks(self: any, dt: number): boolean -- he stands still for it
	if self.unsaid and not self.hush then
		if self.sign then
			self.sprite:mark(self.sign)
			self.sign, self.pause = nil, 0.5
		end
		self.pause = (self.pause or 0) - dt
		if self.pause > 0 then
			return true
		end
		self.unsaid, self.read = false, 2.2 + 0.04 * #self.words
		self.sprite:mark(nil)
		self.sprite:play(self.mood or (self.task.act or {}).say or "talk", true)
		self.bubble:say(self.words, self.task.picture)
		self.mood = nil
	elseif self.bubble.mode == "open" and not self.bubble.talking then
		self.read -= dt
		if self.read <= 0 then
			self.bubble:hide()
		end
	end
	return self.bubble.talking
end
return Lead
