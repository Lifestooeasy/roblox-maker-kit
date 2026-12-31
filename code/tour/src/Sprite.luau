--!strict
-- Sprite.luau: the figure, for a screen or for a billboard in the world: its pictures (or the stand-in, or a real body: Body), and what makes them alive: squash, bob, a turn like a sheet of paper.
--   local sprite = Sprite.new(parent, figure, look, folder?)     folder: a figure with a body stands there in the world, and the parent carries only his mark, his sign and the tap     sprite.root: a Frame whose lower middle are his feet: give it a Size and a Position
--     sprite:play(motion)          begins it, if it does not play already      sprite:face("left" | "right")     turns round, thin in the middle of the turn
--     sprite:kick(v)               a wobble: 5 a landing, 3 a tap              sprite.flat, sprite.lean, sprite.up     what the one who moves him adds: squash, degrees, share of his height off the ground
--     sprite:hold(got?)            the sign: a picture (Look.picture), or { both = { a, b } }: the two that belong together; held up while `sign` plays or before his belly; nil: away
--     sprite:mark("!"?)            a sign over his head before the words: "!" something is new, "..." he thinks, or a picture; nil: away
--     sprite:ready(dt) -> boolean  is he made? (a body takes a moment)      sprite:rests(dt)     every frame in which he is not there     sprite.mouth, sprite.place, sprite.size     Walker and Actor say it: how far his mouth is open; { at, up, toward, eye }; he pops up
--     sprite:step(dt, calm?)       every frame; calm: he stands still, only his pictures of motions stay (the first one)
local Look, Figure, Motion, Puppet = require("./Look"), require("./Figure"), require("./Motion"), require("./Puppet")
local Body = require("./Body")
local make = Look.make
local TURN = 0.16 -- seconds
local Sprite = {}
Sprite.__index = Sprite

function Sprite.new(parent: Instance, figure: any, look: any, folder: Instance?): any
	local root = make("Frame", { Name = "Guide", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0.5, 1), Parent = parent })
	local hinge = make("Frame", { Name = "Hinge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(1, 2), Parent = root }) -- its middle are his feet: a thing turns round its middle
	local body = make("Frame", { Name = "Body", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.5), Parent = hinge })
	local self = {
		root = root, hinge = hinge, body = body, figure = figure, look = look, spring = Motion.spring(), flat = 0, lean = 0, up = 0,
		t = 0, side = "right", shown = "right", turned = 1, plan = Figure.plan(figure, "idle"), asked = "idle",
	} :: any
	if figure.body then
		self.soft, self.folder, self.yaw, self.mouth, self.size, self.waited, self.away, self.orders = figure.soft or 0.6, folder, 0, 0, 1, 0, 0, {}
	elseif Figure.drawn(figure) then
		self.puppet, self.soft = Puppet.new(body, figure.colours), 1
	else
		self.image, self.soft = make("ImageLabel", { Name = "Picture", Size = UDim2.fromScale(1, 1), Position = UDim2.fromScale(0, figure.foot or 0), Parent = body }), figure.soft or 0.6
	end
	return setmetatable(self, Sprite)
end
function Sprite.ready(self: any, dt: number): boolean
	if not self.figure.body or self.puppet then
		return true
	end
	self.away = 0
	if self.doll then
		if self.hidden then
			self.hidden = false
			if self.doll.show then
				self.doll:show(true)
			end
		end
		if not self.doll.ready or self.doll:ready() then
			self.waited = 0
			return true
		end
	elseif not self.making then
		self.making = true
		task.spawn(function()
			local ok, got = pcall(if self.folder then self.figure.body.model else self.figure.body.view, self.folder or self.body)
			self.making = false
			if ok and got and self.dead then
				got:destroy()
			elseif ok and got then
				self.doll = got
			elseif not self.dead then -- he cannot be made: better the stand-in than nobody
				warn("tour: his body: " .. tostring(got))
				self.puppet, self.soft = Puppet.new(self.body, self.figure.colours), 1
			end
		end)
	end
	self.waited += dt
	return self.waited > Body.MOST
end
function Sprite.rests(self: any, dt: number)
	if self.doll then
		if not self.hidden then
			self.hidden = true
			if self.doll.show then
				self.doll:show(false)
			end
		end
		self.away += dt
		if self.away > Body.KEEPS then
			self.doll:destroy()
			self.doll, self.hidden = nil, false
		end
	end
end
local function posed(self: any, dt: number, calm: boolean?, wide: number, tall: number, up: number, turn: number, wobble: number) -- a body: he turns, and is no sheet of paper
	local doll, o, place = self.doll, self.orders, self.place
	local own = Body.OWN[self.asked] or calm
	local k, flat = if own then 0 else self.soft, if calm then 0 else self.flat + wobble
	self.yaw = Body.turn(self.yaw, Body.yaw(place, self.side, self.asked), dt, calm)
	local off = up * k + (if calm then 0 else self.up)
	self.body.Position, self.hinge.Rotation = UDim2.fromScale(0.5, 0.5 * (1 - (if place then 0 else off))), if place or calm then 0 else self.lean + turn * k * (if self.side == "left" then -1 else 1)
	o.dt, o.motion, o.t, o.mouth, o.yaw, o.calm, o.size = dt, self.asked, if calm then 0 else self.t, self.mouth, self.yaw, calm == true, self.size
	o.wide, o.tall, o.roll = wide * k + flat, math.max(-0.8, tall * k - flat), if place then turn * k else 0
	o.air = off > 0.04 or place ~= nil and place.up > 0.12
	if place then
		place.last = self.yaw
		local d = if o.at then place.at - o.at else Vector3.zero
		o.at, o.eye, o.up = place.at, place.eye, place.up + off * place.high
		o.pace = if dt > 0 then math.min(60, (d * Vector3.new(1, 0, 1)).Magnitude / dt) else 0
	end
	doll:pose(o)
end
function Sprite.play(self: any, name: string, again: boolean?)
	local motion = if name == "run" and self.figure.manner then self.figure.manner.run or name else name
	if motion ~= self.asked or again then
		self.asked, self.plan, self.t = motion, Figure.plan(self.figure, motion), 0
		self:board()
	end
end
function Sprite.face(self: any, side: string)
	self.side = side
end
function Sprite.kick(self: any, v: number)
	self.spring:kick(v)
end
function Sprite.board(self: any) -- where the sign is just now
	if not self.sign then
		return
	end
	local m = self.plan.pictures
	local b = m and self.plan.own and m.board
	self.sign.back.BackgroundTransparency, self.sign.edge.Transparency = if b then 1 else 0, if b then 1 else 0 -- a painted board has its own wood
	local x, y, w, h = 0.24, 0.64, 0.52, 0.33
	if self.sign.many > 1 then
		x, w = 0.12, 0.76
	end
	if b then
		x, y, w, h = b[1], b[2] + (self.figure.foot or 0), b[3], b[4]
	end
	self.sign.back.Position, self.sign.back.Size = UDim2.fromScale(x, y), UDim2.fromScale(w, h)
end
function Sprite.hold(self: any, got: any?)
	if self.sign then
		self.sign.back:Destroy()
		self.sign = nil
	end
	local pictures = {}
	for _, one in if type(got) == "table" and got.both then got.both else { got } do
		table.insert(pictures, Look.picture(one))
	end
	if #pictures > 0 then
		local edge = make("UIStroke", { Thickness = 0.05, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Color = Color3.fromHex("8A5A2B") })
		local back = make("Frame", { Name = "Sign", BackgroundColor3 = Color3.fromHex("FFF1D0"), ZIndex = 12, Parent = self.body }, Look.round(0.16), edge)
		for i, picture in pictures do
			picture.Name, picture.AnchorPoint, picture.ZIndex, picture.Parent = "Picture", Vector2.new(0.5, 0.5), 13, back
			picture.Position, picture.Size = UDim2.fromScale((i - 0.5) / #pictures, 0.5), UDim2.fromScale(0.88 / #pictures, 0.86)
		end
		self.sign = { back = back, edge = edge, many = #pictures }
		self:board()
	end
end
function Sprite.mark(self: any, mark: any?)
	if self.over then
		self.over:Destroy()
		self.over = nil
	end
	if mark then
		local over = make("Frame", { Name = "Mark", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, -0.02), Size = UDim2.fromScale(0.34, 0.34), BackgroundColor3 = self.look.paper, ZIndex = 14, Parent = self.root },
			Look.round(1), make("UIStroke", { Thickness = 0.08, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Color = self.look.ink }))
		local picture = if type(mark) == "string" and #mark <= 3 then nil else Look.picture(mark)
		if picture then
			picture.AnchorPoint, picture.Position, picture.Size, picture.ZIndex, picture.Parent = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.72, 0.72), 15, over
		else
			make("TextLabel", { Size = UDim2.fromScale(1, 0.9), Position = UDim2.fromScale(0, 0.05), Text = tostring(mark), TextScaled = true, FontFace = self.look.font, TextColor3 = self.look.accent, ZIndex = 15, Parent = over })
		end
		self.over, self.marked = over, 0
	end
end
function Sprite.step(self: any, dt: number, calm: boolean?)
	self.t += dt
	if self.over then
		self.marked += dt
		local s = if calm then 1 else math.min(1, self.marked / 0.1) * (1 + 0.3 * math.exp(-10 * self.marked) * math.cos(self.marked * 28))
		self.over.Size = UDim2.fromScale(0.34 * s, 0.34 * s)
	end
	local move = Motion.MOVES[self.plan.move] or Motion.MOVES.idle
	local wide, tall, up, turn = move(self.t)
	local wobble = self.spring:step(dt)
	if self.side ~= self.shown or self.turned < 1 then -- the turn: at its middle he is a thin line and the picture changes
		self.turned = if self.side ~= self.shown and self.turned >= 1 then 0 else math.min(1, self.turned + dt / TURN)
		if self.turned >= 0.5 then
			self.shown = self.side
		end
	end
	if calm then
		wide, tall, up, turn, wobble, self.turned, self.shown = 0, 0, 0, 0, 0, 1, self.side
	end
	if self.figure.body and not self.puppet then
		if self.doll then
			posed(self, dt, calm, wide, tall, up, turn, wobble)
		end
		return
	end
	local left = self.shown == "left"
	local flat = self.flat + wobble
	local thin = math.max(0.08, math.abs(math.cos(self.turned * math.pi)))
	self.body.Size = UDim2.fromScale((1 + wide * self.soft + flat) * thin, 0.5 * math.max(0.2, 1 + tall * self.soft - flat))
	self.body.Position = UDim2.fromScale(0.5, 0.5 * (1 - up * self.soft - (if calm then 0 else self.up)))
	self.hinge.Rotation = turn * self.soft * (if left then -1 else 1) + (if calm then 0 else self.lean)
	local t = if calm then 0 else self.t
	if self.puppet then
		self.puppet:pose(self.plan.motion, t, left)
	else
		local cell = Figure.cell(self.figure, self.plan, t, left)
		if cell then
			self.image.Image, self.image.ImageRectOffset, self.image.ImageRectSize = cell.image, Vector2.new(cell.x, cell.y), Vector2.new(cell.w, cell.h)
		end
	end
end
function Sprite.destroy(self: any)
	self.dead = true
	if self.doll then
		self.doll:destroy()
		self.doll = nil
	end
	self.root:Destroy()
end
return Sprite
