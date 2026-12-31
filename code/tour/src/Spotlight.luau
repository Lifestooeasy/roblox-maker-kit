--!strict
-- Spotlight.luau: THE SCREEN GOES GREY BUT FOR THE BUTTON THAT IS MEANT. Only where a game asks for it (look.spotlight = 1, 2 or 3; nil: never). When it comes and goes: Beam.
--   local spot = Spotlight.new(view, look, { calm, off = () -> { box }, presses?, thumb? })     view: the layer of Glow (over the game, under the guide)
--     spot.more = { button }?: they do just as well, the hole takes them in
--     spot:at(button?, key?, step?)      spot:due() -> is it there, or about to come      spot:step(dt, may)      spot:destroy()      spot.beam.on
-- THE GREY NEVER TAKES A TAP: nothing of it is a button. It only HEARS where a finger comes down: beside the button, on something else that can be pressed, and it fades and does not come back for that step (Beam.beside); that press arrives as ever.
--     o.presses = () -> { box }: the other buttons of the game      o.thumb = () -> { box }: Roblox's thumbstick and jump button: whoever walks has pressed nothing else
-- LOOKS: 1 grey with a round, soft hole and an arrow      2 grey, the button as if lifted out of it: a hole of its own shape, a bright edge, light round it, an arrow      3 light grey, rings that run outward, no arrow: the guide stands beside it (Seat)
-- The grey is ONE CanvasGroup: its pieces lie over each other at the corners of the hole, and nobody sees it, because the group as a whole is clear, not the pieces.
local Beam, Look, Motion = require("./Beam"), require("./Look"), require("./Motion")
local Inputs, Guis = game:GetService("UserInputService"), game:GetService("GuiService")
local make = Look.make
local OUT = 90 -- pixels that the grey reaches over the edges of the view (notch, Roblox's bar)
local SOFT = { 5, 6 } -- the soft edge of the round hole: so many rings, so many pixels each
local KINDS = {
	{ dark = 0.66, round = true, arrow = true },
	{ dark = 0.7, edge = true, arrow = true },
	{ dark = 0.38, rings = true },
} :: { any }
local RING = 1.3 -- seconds that a ring takes on its way outward
local TURN = { top = 0, bottom = 180, left = -90, right = 90 } :: { [string]: number } -- the arrow is drawn pointing down

local Spotlight = {}
Spotlight.__index = Spotlight
function Spotlight.new(view: any, look: any, o: any): any
	return setmetatable({ view = view, look = look, o = o, beam = Beam.new(look.firm == true), kind = KINDS[look.spotlight] or KINDS[2], dark = 0, t = 0 }, Spotlight)
end
function Spotlight.at(self: any, ui: any, key: string?, step: string?)
	if ui ~= self.ui then
		if self.link then
			self.link:Disconnect()
			self.link = nil
		end
		self.ui = ui
		if ui then
			local button = if ui:IsA("GuiButton") then ui else ui:FindFirstAncestorWhichIsA("GuiButton")
			self.link = button and button.Activated:Connect(function()
				self.went = ui
				self.beam:pressed()
			end)
		end
	end
	self.beam:mean(if ui then key else nil, step)
	if ui and self.went and ui ~= self.went then -- pressed, and now ANOTHER button of the same name is meant (Play, and on the next page Play again): that one is lit at once
		self.went = nil
		self.beam:anew()
	end
end
function Spotlight.due(self: any): boolean
	return self.ui ~= nil and self.beam:due()
end
local function within(boxes: { { number } }, x: number, y: number): boolean
	for _, b in boxes do
		if x >= b[1] and x <= b[3] and y >= b[2] and y <= b[4] then
			return true
		end
	end
	return false
end
local function other(self: any, input: any, taken: boolean): boolean -- did they press something else?
	local kind = input.UserInputType
	if input.KeyCode == Enum.KeyCode.ButtonA then
		local chosen = Guis.SelectedObject
		return chosen ~= nil and chosen ~= self.ui
	elseif kind ~= Enum.UserInputType.Touch and kind ~= Enum.UserInputType.MouseButton1 then
		return false
	end
	local at, o = Vector2.new(input.Position.X, input.Position.Y) - self.view.AbsolutePosition, self.o
	if self.last and within({ self.last }, at.X, at.Y) then
		return false
	end
	return o.presses ~= nil and within(o.presses(), at.X, at.Y) or taken and not (o.thumb and within(o.thumb(), at.X, at.Y))
end

-- the arrow: a shaft and two strokes for its head, first all in ink and larger, then in the colour of the light. Its point is the lower middle of `post`
local function arrow(self: any, long: number)
	local post = make("Frame", { Name = "Arrow", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(long, long), ZIndex = 6, Parent = self.root })
	local wide = long * 0.24
	for layer, colour in { self.look.ink, self.look.glow } do
		local more = if layer == 1 then long * 0.07 else 0
		local function bar(name: string, x: number, y: number, l: number, turn: number)
			make("Frame", { Name = name .. layer, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(wide + 2 * more, l + 2 * more), Rotation = turn, BackgroundTransparency = 0, BackgroundColor3 = colour, ZIndex = layer, Parent = post }, Look.round(0.5))
		end
		local reach = long * 0.52
		local off = (reach - wide) / 2 * math.sin(math.rad(45))
		bar("Shaft", long / 2, long * 0.45, long * 0.82, 0)
		bar("Left", long / 2 - off, long * 0.86 - off, reach, -45)
		bar("Right", long / 2 + off, long * 0.86 - off, reach, 45)
	end
	self.arrow, self.long = post, long
end
local function build(self: any)
	local look, kind = self.look, self.kind
	self.root = make("Frame", { Name = "Spotlight", Size = UDim2.fromScale(1, 1), ZIndex = -5, Parent = self.view })
	local grey = make("CanvasGroup", { Name = "Grey", Position = UDim2.fromOffset(-OUT, -OUT), Size = UDim2.new(1, 2 * OUT, 1, 2 * OUT), BackgroundTransparency = 1, GroupTransparency = 1, ZIndex = 1, Parent = self.root })
	self.grey, self.sides = grey, {}
	self.hears = Inputs.InputBegan:Connect(function(input, taken)
		if self.beam.on and other(self, input, taken) then
			self.beam:beside()
		end
	end)
	for i = 1, 4 do
		self.sides[i] = make("Frame", { Name = "Side" .. i, BackgroundTransparency = 0, BackgroundColor3 = look.ink, Parent = grey })
	end
	self.round, self.fill = make("UICorner", {}), make("UIStroke", { Color = look.ink, Transparency = 0 })
	self.hole = make("Frame", { Name = "Hole", Parent = grey }, self.round, self.fill)
	self.soft = {}
	if kind.round then
		for i = 1, SOFT[1] do -- from its edge inward, each a little clearer
			local round = make("UICorner", {})
			self.soft[i] = { round = round, frame = make("Frame", { Name = "Soft" .. i, Parent = grey }, round, make("UIStroke", { Color = look.ink, Thickness = SOFT[2], Transparency = i / (SOFT[1] + 1) })) }
		end
	end
	self.lines = {}
	for i, line in (if kind.edge then { { 0, 4, look.shine, 0 }, { 4, 5, look.glow, 0 }, { 9, 7, look.glow, 0.5 }, { 16, 10, look.glow, 0.8 } } elseif kind.rings then { { 2, 5, look.glow, 0 }, { 0, 5, look.glow, 0, 0 }, { 0, 5, look.glow, 0, 0.5 } } else {}) :: { any } do
		local round, stroke = make("UICorner", {}), make("UIStroke", { Color = line[3], Thickness = line[2], Transparency = 1 })
		self.lines[i] = { off = line[1], clear = line[4], late = line[5], round = round, stroke = stroke, frame = make("Frame", { Name = "Line" .. i, ZIndex = 4, Parent = self.root }, round, stroke) }
	end
	if kind.arrow then
		arrow(self, math.clamp(math.floor(self.view.AbsoluteSize.Y * 0.2), 72, 124))
	end
end
local function lay(self: any, box: { number }) -- everything round the button
	local kind, size = self.kind, self.view.AbsoluteSize
	local ui = self.ui or self.was
	local calm = self.o.calm()
	local breath = if calm then 0.5 else Motion.breath(self.t, 1)
	local w, h = box[3] - box[1], box[4] - box[2]
	local corner = ui and ui:FindFirstChildOfClass("UICorner")
	local r = if corner then math.min(math.min(w, h) / 2, corner.CornerRadius.Scale * math.min(w, h) + corner.CornerRadius.Offset) else 6
	local l, t, right, down = box[1], box[2], box[3], box[4]
	if kind.round then
		local x, y = (l + right) / 2, (t + down) / 2
		r = math.sqrt(w * w + h * h) / 2 + 12 + SOFT[1] * SOFT[2] * 0.5 + (1 - self.dark) * 160 -- it closes in from outside
		l, t, right, down = x - r, y - r, x + r, y + r
	end
	local full = { size.X + 2 * OUT, size.Y + 2 * OUT }
	local L, T, R, D = l + OUT, t + OUT, right + OUT, down + OUT -- in the grey
	for i, one in { { 0, 0, full[1], T }, { 0, D, full[1], full[2] - D }, { 0, T, L, D - T }, { R, T, full[1] - R, D - T } } do
		local at, much = UDim2.fromOffset(one[1], one[2]), UDim2.fromOffset(math.max(0, one[3]), math.max(0, one[4]))
		self.sides[i].Position, self.sides[i].Size = at, much
	end
	self.hole.Position, self.hole.Size, self.round.CornerRadius, self.fill.Thickness = UDim2.fromOffset(L, T), UDim2.fromOffset(R - L, D - T), UDim.new(0, r), r * 0.42 + 2 -- the stroke fills what is left in the corners
	for i, one in self.soft do
		local off = i * SOFT[2]
		one.frame.Position, one.frame.Size, one.round.CornerRadius = UDim2.fromOffset(L + off, T + off), UDim2.fromOffset(math.max(0, R - L - 2 * off), math.max(0, D - T - 2 * off)), UDim.new(0, math.max(0, r - off))
	end
	for _, line in self.lines do
		local off, clear = line.off + (if line.off > 0 then breath * 3 else 0), line.clear + (if line.off > 0 then (1 - breath) * 0.3 * (1 - line.clear) else 0)
		if line.late then -- a ring on its way outward
			local u = if calm then 0.3 else (self.t / RING + line.late) % 1
			off, clear = 4 + u * 34, 0.1 + 0.9 * u
		end
		line.frame.Position, line.frame.Size = UDim2.fromOffset(box[1] - off, box[2] - off), UDim2.fromOffset(w + 2 * off, h + 2 * off)
		line.round.CornerRadius, line.stroke.Transparency = UDim.new(0, (if corner then math.min(math.min(w, h) / 2, corner.CornerRadius.Scale * math.min(w, h) + corner.CornerRadius.Offset) else 6) + off), 1 - (1 - clear) * self.dark
	end
	if self.arrow then
		local long = self.long
		local side = Beam.side(box, size.X, size.Y, long + 26, self.o.off())
		local bob = (if calm then 4 else 4 + 10 * (0.5 + 0.5 * math.sin(self.t * 7))) + long / 2 + (if kind.edge then 12 else 4)
		local x, y = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2
		x, y = if side == "left" then box[1] - bob elseif side == "right" then box[3] + bob else x, if side == "top" then box[2] - bob elseif side == "bottom" then box[4] + bob else y
		self.arrow.Position, self.arrow.Rotation = UDim2.fromOffset(x, y), TURN[side]
		self.arrow.Visible = self.dark > 0.5
	end
end
local function open(ui: any): boolean -- can it be pressed at all? What cannot holds nobody
	local button = if ui:IsA("GuiButton") then ui else ui:FindFirstAncestorWhichIsA("GuiButton")
	return button == nil or button.Interactable ~= false
end
local function away(self: any)
	if self.root then
		self.hears:Disconnect()
		self.root:Destroy()
		self.root, self.arrow, self.dark = nil, nil, 0
	end
end
function Spotlight.step(self: any, dt: number, may: boolean)
	local box = if self.ui and open(self.ui) then Look.box(self.ui, self.view.AbsolutePosition) else nil
	for _, thing in if box then self.more or {} else {} do -- other buttons that do just as well: one hole for all
		local b = Look.box(thing, self.view.AbsolutePosition)
		box = if b and box then { math.min(box[1], b[1]), math.min(box[2], b[2]), math.max(box[3], b[3]), math.max(box[4], b[4]) } else box
	end
	local on = self.beam:step(dt, may and box ~= nil)
	self.t += dt
	self.dark += ((if on then 1 else 0) - self.dark) * math.min(1, dt * (if on then 7 else 12))
	if self.dark < 0.03 and not on then
		away(self)
		return
	end
	if not self.root then
		build(self)
	end
	if box then
		self.last, self.was = box, self.ui
	end
	self.grey.GroupTransparency = 1 - self.kind.dark * self.dark
	if self.last then
		lay(self, self.last)
	end
end
function Spotlight.destroy(self: any)
	self:at(nil)
	away(self)
end
return Spotlight
