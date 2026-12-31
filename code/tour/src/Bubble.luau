--!strict
-- Bubble.luau: what he says. It opens beside his head, the letters come at 50 a second (look.letters) with a soft babble, the word that counts in colour; done speaking it shrinks to a small tag with the goal, and stays.
--   local bubble = Bubble.new(parent, look, { play = (sound, pitch?) -> (), tapped = () -> (), large?, name?, room? })     large: on a large screen it is larger (Look.letters), tall() -> how high the screen is, else that of the parent; name: on a small plate at its upper edge; room: the widest it may be, in pixels
--     bubble:gap() -> pixels from him to it: its point is there
--     bubble:measure(say, picture?) -> w, h          how large it will be: Places needs it before it opens          bubble:small(goal) -> w, h     the same for the tag
--     bubble:say(say, picture?)      opens and speaks      bubble:tag(goal)      goal = { words, picture?, count? }: becomes the tag; again and again: the count is kept true      bubble:hide()
--     bubble:place(box, side, x?)    where it lies ({ l, t, r, b }); side: on which side of HIM it is ("left" "right" "top"): its point is on the other one; x: where he stands, for "top"
--     bubble:step(dt, calm?)         every frame       bubble.talking     letters still come       bubble.mode     "shut" "open" "tag"
-- A tap on it calls `tapped`; while letters come it first shows all of them.
local Look, Wording = require("./Look"), require("./Wording")
local make = Look.make
local WIDEST, PAD, TALL = 0.36, 14, 1.18 -- share of the screen a line may have; pixels round the words; a line, shares of its letters
local PAUSE = { [","] = 0.12, ["."] = 0.2, ["!"] = 0.2, ["?"] = 0.2, ["\n"] = 0.05 } -- seconds he takes a breath
local NAME = 10 -- pixels: so much of the name stands over the edge
local Bubble = {}
Bubble.__index = Bubble
local function tag(self: any): number -- the letters of the small tag, one size below those he speaks in
	return if self.size > self.look.size then self.look.size else self.look.small
end

function Bubble.new(parent: Instance, look: any, o: any): any
	local root = make("Frame", { Name = "Bubble", Visible = false, ZIndex = 20, Parent = parent })
	local pop = make("UIScale", { Parent = root })
	local edge = make("UIStroke", { Thickness = look.outline, Color = look.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local plate = make("Frame", { Name = "Plate", BackgroundColor3 = look.paper, ZIndex = 21, Parent = root }, Look.round(0, look.round), edge)
	local tail = make("Frame", { Name = "Tail", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, BackgroundColor3 = look.paper, ZIndex = 20, Parent = root }, make("UIStroke", { Thickness = look.outline, Color = look.ink }))
	local join = make("Frame", { Name = "Join", AnchorPoint = Vector2.new(0.5, 0.5), Rotation = 45, BackgroundColor3 = look.paper, ZIndex = 22, Parent = root }) -- the same without its edge, in the same place: it opens the plate's edge just as wide as the point is
	local label = make("TextLabel", { Name = "Says", RichText = true, FontFace = look.face, TextColor3 = look.ink, TextSize = look.size, LineHeight = 1, ZIndex = 23, Parent = root })
	local name = o.name and make("TextLabel", { Name = "Name", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(12, 0), AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 19), Rotation = -2, BackgroundColor3 = look.accent, Text = o.name, FontFace = look.face, TextColor3 = look.paper, TextSize = 15, ZIndex = 25, Parent = plate },
		Look.round(0, 8), make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }))
	local count = make("TextLabel", { Name = "Count", FontFace = look.face, TextColor3 = look.good, TextSize = look.size, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 23, Parent = root })
	local self = setmetatable({
		root = root, pop = pop, plate = plate, tail = tail, join = join, label = label, count = count, name = name, look = look, o = o, wide = Look.ruler(parent, look),
		mode = "shut", talking = false, letters = 0, shown = 0, wait = 0, since = 0, box = { 0, 0, 10, 10 }, side = "right", said = "", size = look.size, heard = 0,
	}, Bubble) :: any
	self.touch = Look.touch(root, 26)
	self.link = self.touch.Activated:Connect(function()
		if self.talking then
			self.shown = self.letters
		else
			o.tapped()
		end
	end)
	return self
end
local function unit(self: any): number -- how much larger than on a phone everything of it is
	if self.o.large then
		self.size = Look.letters(self.look, if self.o.tall then self.o.tall() else (self.root.Parent :: any).AbsoluteSize.Y)
	end
	return self.size / self.look.size
end
function Bubble.gap(self: any): number -- pixels from him to it: its point has room there
	return math.ceil(10 * unit(self))
end
function Bubble.lines(self: any, say: string): (string, number, number) -- broken, how wide, how many
	local parent, u = self.root.Parent :: any, unit(self)
	local room = if self.o.room then self.o.room * u else math.max(150, math.min(300 * u, parent.AbsoluteSize.X * WIDEST))
	say = Wording.read(say, self.look.read)
	local text = Wording.broken(say, function(plain)
		return self.wide(plain, self.size)
	end, room * 0.72)
	local widest, n = 0, 0
	for _, one in string.split(Wording.plain(text), "\n") do
		widest, n = math.max(widest, self.wide(one, self.size)), n + 1
	end
	return text, widest, n
end
function Bubble.measure(self: any, say: string, picture: any?): (number, number)
	local _, wide, n = self:lines(say)
	local u = unit(self)
	local h = math.ceil(n * self.size * TALL + PAD * u * 1.3)
	h = (if picture then math.max(h, 44 * u) else h) + (if self.name then 4 * u else 0)
	return math.ceil(math.max(if self.name then self.wide(self.o.name, 14 * u) + 44 * u else 0, wide + PAD * u * 2 + 2 + (if picture then h - 6 else 0))), math.ceil(h + (if self.name then NAME * u else 0))
end
local function amount(goal: any): string
	if not goal.count then
		return ""
	end
	local have, of = goal.count()
	return if of then `{math.min(have, of)}/{of}` else tostring(have)
end
function Bubble.small(self: any, goal: any): (number, number)
	local size, h = tag(self), math.ceil(tag(self) * TALL + 14)
	local n = amount(goal)
	return math.ceil(self.wide(Wording.read(goal.words, self.look.read), size) + 24 + (if n == "" then 0 else self.wide(n, size) + 9) + (if goal.picture then h - 4 else 0)), h
end
local function pictured(self: any, got: any, side: number, drop: number)
	if got ~= self.got then
		if self.icon then
			self.icon:Destroy()
			self.icon = nil
		end
		self.got, self.icon = got, Look.picture(got)
		if self.icon then
			self.icon.Name, self.icon.ZIndex, self.icon.Parent = "Picture", 23, self.root
		end
	end
	if self.icon then
		self.icon.Position, self.icon.Size = UDim2.new(0, 6, 0.5, drop - side / 2), UDim2.fromOffset(side, side)
	end
end
function Bubble.say(self: any, say: string, picture: any?)
	local text = self:lines(say)
	local _, h = self:measure(say, picture)
	local u = unit(self)
	local pad, high = PAD * u, if self.name then NAME * u else 0
	h -= high
	pictured(self, picture, h - 14, high / 2)
	self.mode, self.said, self.talking, self.shown, self.wait, self.heard, self.since = "open", say, true, 0, 0, 0, 0
	self.plain = Wording.plain(text)
	self.letters = utf8.len(self.plain) or #self.plain
	self.label.Text, self.label.TextSize, self.label.MaxVisibleGraphemes, self.count.Text = Look.rich(text, self.look), self.size, 0, ""
	local left = if self.icon then h - 6 else pad
	self.label.Position, self.label.Size = UDim2.new(0, left, 0, if self.name then high + 2 else 0), UDim2.new(1, -left - pad + 6, 1, if self.name then -high - 2 else 0)
	self.label.TextXAlignment = Enum.TextXAlignment.Left
	self.root.Visible, self.pop.Scale = true, 0.3
	self.o.play("open")
end
function Bubble.tag(self: any, goal: any)
	local w, h = self:small(goal)
	local size = tag(self)
	local key = `{goal.words} {amount(goal)}`
	if self.mode == "tag" and key == self.key then
		return w, h
	end
	if self.mode ~= "tag" then
		self.since, self.pop.Scale = 0, 0.8
	elseif self.key then -- one more: it hops
		self.pop.Scale = 1.14
	end
	self.key = key
	pictured(self, goal.picture, h - 10, 0)
	self.mode, self.talking = "tag", false
	self.label.Text, self.label.TextSize, self.label.MaxVisibleGraphemes = Look.rich(Wording.read(goal.words, self.look.read), self.look), size, -1
	local left = if self.icon then h else 12
	self.label.Position, self.label.Size = UDim2.fromOffset(left, 0), UDim2.new(1, -left, 1, 0)
	self.count.Text, self.count.TextSize, self.count.Size = amount(goal), size, UDim2.new(1, -11, 1, 0)
	self.root.Visible = true
	return w, h
end
function Bubble.hide(self: any)
	self.mode, self.talking, self.key, self.root.Visible = "shut", false, nil, false
end
function Bubble.place(self: any, box: { number }, side: string, x: number?)
	self.box, self.side = box, side
	local u = unit(self)
	local top = if self.name and self.mode ~= "tag" then NAME * u else 0 -- the plate lies lower by what the name stands over it
	local w, h = box[3] - box[1], box[4] - box[2]
	if self.name then
		self.name.Visible = top > 0
		self.name.TextSize, self.name.Size = math.floor(15 * u), UDim2.fromOffset(0, math.floor(19 * u))
	end
	local tall = math.max(h, 44) -- a finger's room, also for the small tag
	local ax, ay = if side == "left" then 1 elseif side == "right" then 0 else math.clamp(((x or box[1]) - box[1]) / w, 0.12, 0.88), if side == "top" then 1 else 0.5 -- it grows out of the end that is next to him
	self.root.AnchorPoint, self.root.Size = Vector2.new(ax, ay), UDim2.fromOffset(w, tall)
	self.root.Position = UDim2.fromOffset(box[1] + w * ax, if side == "top" then box[4] + (tall - h) / 2 else box[2] + h / 2)
	self.plate.AnchorPoint, self.plate.Position, self.plate.Size = Vector2.new(0.5, 0.5), UDim2.new(0.5, 0, 0.5, top / 2), UDim2.fromOffset(w, h - top)
	-- its point: a square on its corner whose middle lies on the plate's edge, so that a whole half of it stands out; never so near to a corner that the round of it is cut
	local side_ = math.floor(math.min(15 * u, (h - top - 2 * self.look.round) / 1.42 + 6))
	local half, on = side_ * 0.71, self.look.round * 0.7
	local low = math.clamp(20 * u - h / 2 + top, math.min(0, -(h - top) / 2 + half + on) + top / 2, top / 2)
	local at = if side == "top" then UDim2.new(ax, 0, 0.5, h / 2 - 1) else UDim2.new(ax, if side == "left" then -1 else 1, 0.5, low)
	self.tail.Position, self.join.Position, self.tail.Size, self.join.Size = at, at, UDim2.fromOffset(side_, side_), UDim2.fromOffset(side_, side_)
end
function Bubble.mouth(self: any): number -- how far the mouth is open of whoever says it: 0 to 1
	return if self.talking then math.abs(math.sin(self.shown * 0.45)) else 0
end
function Bubble.step(self: any, dt: number, calm: boolean?)
	if self.mode == "shut" then
		return
	end
	self.since += dt
	local s = self.pop.Scale
	self.pop.Scale = if calm then 1 elseif self.mode == "open" and self.since < 0.12 then math.min(1.08, s + dt * 6.5) else s + (1 - s) * math.min(1, dt * 14)
	if not self.talking then
		return
	end
	if calm then
		self.shown = self.letters
	elseif self.wait > 0 then
		self.wait -= dt
	else
		self.shown = math.min(self.letters, self.shown + dt * self.look.letters)
	end
	local n = math.floor(self.shown)
	if n > self.heard then
		local a = utf8.offset(self.plain, n) or #self.plain
		local letter = string.sub(self.plain, a, a)
		if n < self.letters then
			self.wait = PAUSE[letter] or 0
			if n // 3 > self.heard // 3 and string.find(letter, "%w") then -- a soft sound with every third letter, never the same one twice
				self.o.play("babble", 0.95 + (string.byte(letter) * 7 + n) % 6 * 0.07)
			end
		end
		self.heard = n
	end
	self.label.MaxVisibleGraphemes = if self.shown >= self.letters then -1 else n
	if self.shown >= self.letters then
		self.talking = false
	end
end
function Bubble.destroy(self: any)
	self.link:Disconnect()
	self.root:Destroy()
end
return Bubble
