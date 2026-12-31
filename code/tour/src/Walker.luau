--!strict
-- Walker.luau: he in the world: a paper figure a little higher than an avatar, always turned to the camera, with a round shadow. He runs ahead, looks back, waves, and stands beside the thing he means.
--   local walker = Walker.new(gui, figure, look, o)      gui: PlayerGui, or a folder in it (his billboards lie there, so that a tap on him counts)
--     o = { play = (sound, pitch?) -> (), calm = () -> boolean, root = () -> BasePart?, tapped = () -> (), strip? = () -> number, taken? = () -> { box } }     taken: buttons and panels, in pixels as the camera counts them: neither he, where he comes, nor his words lie on them     strip: down to there (pixels) the screen belongs to the card of the goal: his words move down beside him
--     walker:ask({ say, at = () -> Vector3 | Instance | function, way?, stand?, act?, holds?, mark?, chase? })     he pops up before the one who plays, says it, and runs
--       way: { Vector3 }: he walks only on this line (never through walls); without it straight on, on the ground       stand: "beside" (as a rule) or "on": in the very place that is meant
--       said: he has said it already (large, on the screen)      chase: what he means runs itself (a thief): he keeps close behind it and does not wait
--     walker:say(words, motion?)     walker:hop(strong?)     walker:cheer(words?, motion?)     walker:flat()  something landed on him: pressed flat, he pops up beside it     walker:react(motion)     something happened: he takes part for a second     walker:leave()     walker:gone()
--     walker:heard() -> boolean     his words are on the screen just now, or about to be: no card beside them (Cast.card)
--     walker:quiet(on)     a page is open: he holds his tongue     walker:step(dt)     every frame     walker.mode: Way's word for what he does
-- What he decides stands in Way (brain): pure, with its numbers.
local Sprite, Bubble, Motion, Way, Look, Ground, Lead = require("./Sprite"), require("./Bubble"), require("./Motion"), require("./Way"), require("./Look"), require("./Ground"), require("./Lead")
local Places, Body = require("./Places"), require("./Body")
local make = Look.make
local HIGH = 6.4 -- studs: an avatar has a little over 5. A figure with a body says it itself (body.high): walker.tall
local BOX, FOOT = 1.7, 0.1 -- a billboard cuts off what stands out of it: it is so much larger than he is, and goes on so far below his feet
local PAPER = 0.62 -- how clear his shadow is
local Walker = {}
Walker.__index = Walker

function Walker.new(gui: Instance, figure: any, look: any, o: any): any
	local folder = make("Folder", { Name = "TourGuide", Parent = workspace })
	local function part(name: string, size: Vector3): any
		return make("Part", { Name = name, Size = size, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Parent = folder })
	end
	local foot, shadow = part("Foot", Vector3.new(0.2, 0.2, 0.2)), part("Shadow", Vector3.new(0.06, 3, 3))
	shadow.Shape, shadow.Color, shadow.Material = Enum.PartType.Cylinder, Color3.new(0, 0, 0), Enum.Material.SmoothPlastic
	local body = make("BillboardGui", { Name = "GuideBody", Adornee = foot, Size = UDim2.fromScale(HIGH * BOX, HIGH * BOX), SizeOffset = Vector2.new(0, 0.5 - FOOT), LightInfluence = 0.15, Active = true, ClipsDescendants = false, ResetOnSpawn = false, Enabled = false, Parent = gui })
	local words = make("BillboardGui", { Name = "GuideWords", Adornee = foot, Size = UDim2.fromOffset(320, 130), SizeOffset = Vector2.new(0, 0.5), StudsOffsetWorldSpace = Vector3.new(0, HIGH + 0.5, 0), LightInfluence = 0, AlwaysOnTop = true, Active = true, ClipsDescendants = false, ResetOnSpawn = false, Enabled = false, Parent = gui })
	local self = setmetatable({
		folder = folder, foot = foot, shadow = shadow, body = body, over = words, look = look, o = o, sprite = Sprite.new(body, figure, look, folder), tall = HIGH, half = if figure.body then (figure.wide or 1) / 2 else 0.39, ground = Ground.new({ folder }),
		phase = "out", t = 0, at = Vector3.zero, drawn = Vector3.zero, brain = Way.brain(), mode = "run", s = 0, hush = false, still = 0, fidgets = 3, read = 0,
	}, Walker) :: any
	local function tapped()
		if self.phase == "here" and not self.bubble.talking then
			self.sprite:kick(3.5)
			o.play("tap")
			o.tapped()
		end
	end
	local touch = make("TextButton", { Name = "Tap", Text = "", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.7, 0.9), ZIndex = 15, Selectable = false, Parent = self.sprite.root })
	self.touch, self.link = touch, touch.Activated:Connect(tapped)
	self.bubble = Bubble.new(words, look, { play = o.play, tapped = tapped, name = if look.name then figure.name else nil, room = 300, large = true, tall = function() return (workspace.CurrentCamera :: Camera).ViewportSize.Y end })
	return self
end

function Walker.appears(self: any, at: Vector3)
	self.at = self.ground:under(at)
	self.toward = nil
	if self.sprite.figure.body then
		self.tall = Body.high(self.sprite.figure, HIGH)
		self.body.Size, self.over.StudsOffsetWorldSpace = UDim2.fromScale(self.tall * BOX, self.tall * BOX), Vector3.new(0, self.tall + 0.5, 0)
	end
	self.drawn, self.phase, self.t = self.at, "in", 0
	self.body.Enabled, self.over.Enabled, self.fresh = true, true, false
	self.sprite:play("cheer")
	self.o.play("hop")
end

-- ---------- what he is told ----------
function Walker.ask(self: any, task: any)
	self.task, self.words, self.mood, self.unsaid, self.sign, self.side, self.way, self.end_, self.told = task, task.say, nil, not task.said, task.mark, nil, nil, nil, nil
	self.brain, self.mode, self.cheers, self.pressed = Way.brain(), "run", false, nil
	self.sprite:hold(nil)
	if self.phase == "go" then
		self.phase = "out"
	end
end
function Walker.say(self: any, words: string, motion: string?)
	self.words, self.mood, self.unsaid = words, motion, true
end
function Walker.hop(self: any, strong: boolean?)
	if self.phase == "here" and not self.hopping then
		self.hopping = { t = 0, high = if strong then 2.4 else 1.3, twice = strong }
		self.o.play("hop")
	end
end
function Walker.cheer(self: any, words: string?, motion: string?)
	if self.phase == "here" and self.task then
		self.cheers = true
		self.sprite:hold(nil)
		self.sprite:play(motion or (self.task.act or {}).done or "cheer", true)
		if words and not self.hush then
			self.words, self.unsaid, self.read = words, false, 9
			self.bubble:say(words)
		else
			self.bubble:hide()
		end
	end
end
function Walker.flat(self: any)
	if self.phase == "here" then
		self.pressed = 0
		self.bubble:hide()
		self.sprite:play("shock", true)
		self.o.play("flat")
	end
end
function Walker.react(self: any, motion: string)
	if self.phase == "here" then
		self.reacts = 1.2
		self.sprite:play(motion, true)
		self.sprite:kick(-3)
	end
end
function Walker.leave(self: any)
	self.task = nil
	self.bubble:hide()
	if self.phase == "in" or self.phase == "here" then
		self.phase, self.t = "go", 0
		self.o.play("leave")
	end
end
function Walker.gone(self: any): boolean
	return self.phase == "out"
end
function Walker.heard(self: any): boolean
	if not self.task or self.hush or not self.o.root() then
		return false
	elseif self.phase == "out" or self.phase == "in" or self.unsaid then
		return true
	elseif self.bubble.mode == "shut" then
		return false
	end
	self:beside(self.over.AbsoluteSize)
	return self.sight == true
end
function Walker.quiet(self: any, on: boolean)
	self.hush = on
	self.over.Enabled = self.body.Enabled and not on
end

-- ---------- every frame ----------
function Walker.step(self: any, dt: number)
	local calm, root = self.o.calm(), self.o.root()
	local sprite, bubble = self.sprite, self.bubble
	if self.phase == "out" then
		self.body.Enabled, self.over.Enabled, self.shadow.Transparency = false, false, 1
		if self.task and root then
			local first = if self.task.chase then Lead.goal(self) else nil
			self.at = root.Position
			if self.task.way and #self.task.way > 0 then
				first = Lead.onward(self, self.task.way, Way.begin(self.task.way, root.Position), root.Position)
			end
			self.side = nil
			self:appears(first or Lead.first(self, root))
		else
			sprite:rests(dt)
		end
		return
	elseif not sprite:ready(dt) and self.phase == "in" then -- he is being made
		return
	end
	sprite.mouth = bubble:mouth()
	self.t += dt
	local size, up = 1, 0
	if self.phase == "in" then
		local done
		local own = self.sprite.figure.manner and self.sprite.figure.manner.come
		if own then
			sprite:play(own)
		end
		size, up, sprite.flat, done = Motion.come(if calm then 9 else self.t, own)
		sprite.up = up
		if done then
			self.phase, sprite.up, sprite.flat = "here", 0, 0
			sprite:kick(5)
			sprite:play("idle")
			self.o.play("land")
		end
	elseif self.phase == "go" then
		local done
		local own = self.sprite.figure.manner and self.sprite.figure.manner.go
		if own then
			sprite:play(own)
		end
		size, up, sprite.flat, done = Motion.go(if calm then 9 else self.t, own)
		sprite.up = up
		if done then
			self.phase, sprite.up, sprite.flat = "out", 0, 0
			sprite:hold(nil)
			sprite:mark(nil)
		end
	elseif self.pressed then -- flat on the ground, then he pops up beside it
		self.pressed += dt
		sprite.flat = 0.8
		if self.pressed > 0.55 then
			self.pressed, sprite.flat = nil, 0
			local _, right = Lead.eye()
			self:appears(self.at + right * 5)
		end
	elseif self.reacts then
		self.reacts = if self.reacts > dt then self.reacts - dt else nil
	elseif root and self.task and not self.cheers and not Lead.speaks(self, dt) then
		Lead.leads(self, dt, root)
	end
	local small = self:fits()
	size *= small
	local high = Motion.hops(self, dt, 0.32) * small
	self.at = self.ground:under(self.at, self.at.Y)
	local y = self.drawn.Y + (self.at.Y - self.drawn.Y) * math.min(1, dt * 14) -- a step in the ground is no jerk
	self.drawn = Vector3.new(self.at.X, if math.abs(self.at.Y - y) > 8 then self.at.Y else y, self.at.Z)
	self.foot.Position = self.drawn + Vector3.new(0, if calm then 0 else high, 0)
	local round = 3 * (if sprite.doll then 0.7 * self.tall / 3 else 1) * size * (1 - math.min(0.5, high * 0.14 + up * 0.5))
	self.shadow.Size, self.shadow.Transparency = Vector3.new(0.06, round, round), PAPER
	self.shadow.CFrame = CFrame.new(self.drawn + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	sprite.root.Size, sprite.root.Position = UDim2.fromScale(size / BOX, size / BOX), UDim2.fromScale(0.5, 1 - FOOT)
	if sprite.doll then
		local me = if root then root.Position else self.drawn
		local to = if self.phase ~= "here" or bubble.talking or self.cheers or sprite.asked == "wave" or sprite.asked == "look" and self.still % 5 > 3.4 then me else self.toward or me -- now and then a look at the one he leads
		sprite.place = sprite.place or {}
		sprite.place.at, sprite.place.up, sprite.place.high, sprite.place.toward, sprite.place.eye, sprite.size = self.drawn, if calm then 0 else high, self.tall, to, me, size
	end
	sprite:step(dt, calm)
	local u = bubble:gap() / 10 -- on a computer his words are larger, and so is what they hang in
	self.over.Size = UDim2.fromOffset(320 * u, 130 * u)
	local room = self.over.AbsoluteSize
	if bubble.mode ~= "shut" and room.X > 0 then
		local w, h = bubble:measure(self.words, self.task and self.task.picture)
		bubble:place({ (room.X - w) / 2, room.Y - 14 - h, (room.X + w) / 2, room.Y - 14 }, "top", room.X / 2)
	end
	if bubble.mode ~= "shut" then
		self:beside(room)
	end
	bubble:step(dt, calm)
end
function Walker.fits(self: any): number -- 1, or less where the camera is so near that he would be large on the screen
	if self.sprite.doll then -- a body is as large as it is
		self.small = 1
		return 1
	end
	local camera = workspace.CurrentCamera
	local far = math.max(1, camera.CFrame:PointToObjectSpace(self.drawn).Z * -1)
	self.small = math.min(1, self.look.near * 2 * far * math.tan(math.rad(camera.FieldOfView) / 2) / self.tall)
	return self.small
end
function Walker.beside(self: any, room: Vector2) -- his words: over his head, or where the card or a button lies there: beside him
	local camera = workspace.CurrentCamera
	local tied = camera:WorldToScreenPoint(self.foot.Position + Vector3.new(0, self.tall + 0.5, 0)) -- where the billboard of the words hangs
	local head = camera:WorldToScreenPoint(self.foot.Position + Vector3.new(0, self.tall * (self.small or 1) + 0.5, 0))
	local foot = camera:WorldToScreenPoint(self.foot.Position)
	self.sight = false
	if room.X < 1 or room.Y < 1 or head.Z <= 0 then
		return
	end
	local w, h = self.bubble:measure(self.words, self.task and self.task.picture)
	local to = Places.words({ head = { head.X, head.Y }, half = math.max(0, foot.Y - head.Y) * self.half, w = w, h = h, screen = { camera.ViewportSize.X, camera.ViewportSize.Y }, strip = if self.o.strip then self.o.strip() else 0, taken = Lead.taken(self), was = self.told })
	self.told = to.side
	local under = not to.ok and Places.covers(to.box, Lead.taken(self)) > 0.25 -- a bar lies there and no side is free: they are not half under it, the card says them
	self.over.Enabled = self.body.Enabled and not self.hush and not under
	local b, whole = to.box, camera.ViewportSize
	self.sight = not under and b[3] > 12 and b[4] > 12 and b[1] < whole.X - 12 and b[2] < whole.Y - 12
	local offset = Vector2.new(((to.box[1] + to.box[3]) / 2 - tied.X) / room.X, 0.5 - (to.low + head.Y - tied.Y) / room.Y)
	self.over.SizeOffset = if self.fresh then self.over.SizeOffset:Lerp(offset, 0.25) else offset
	self.fresh = true
end
function Walker.destroy(self: any)
	self.link:Disconnect()
	self.bubble:destroy()
	self.sprite:destroy()
	self.body:Destroy()
	self.over:Destroy()
	self.folder:Destroy()
end
return Walker
