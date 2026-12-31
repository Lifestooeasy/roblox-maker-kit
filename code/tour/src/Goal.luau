--!strict
-- Goal.luau: the small card that stays on the screen while he is in the world (or has no room on it): a picture, 2 to 4 words, 0/3. A tap on it: "show me".
--   local card = Goal.new(view, look, { play, calm = () -> boolean, taken = () -> { box }, apart? = () -> { box }, tapped = () -> () })     apart: what hangs in the world and needs no card beside it
--     card:show(goal?)      { words, picture?, count? = () -> (have, of) }, or nil: it goes       card:offer(on)     a small "Show me" under it, for whoever is stuck       card:done()    a green tick, then it goes       card:step(dt)
-- It lies where look.goalAt says, and lower if something of the game is there.
local Look, Places = require("./Look"), require("./Places")
local Wording = require("./Wording")
local make = Look.make
local SHOW = "Show me"
local Goal = {}
Goal.__index = Goal

function Goal.new(view: any, look: any, o: any): any
	local large = view.AbsoluteSize.Y >= 600
	local size = if large then look.big * 0.86 else look.size * 0.92
	local pop = make("UIScale", {})
	local root = make("Frame", { Name = "Goal", AnchorPoint = Vector2.new(0.5, 0), Visible = false, ZIndex = 2, Parent = view }, pop)
	local edge = make("UIStroke", { Thickness = look.outline, Color = look.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	local plate = make("Frame", { Name = "Plate", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = look.paper, ZIndex = 3, Parent = root }, Look.round(0, look.round), edge)
	local words = make("TextLabel", { Name = "Words", RichText = true, FontFace = look.face, TextColor3 = look.ink, TextSize = size, ZIndex = 5, Parent = root })
	local count = make("TextLabel", { Name = "Count", FontFace = look.face, TextColor3 = look.good, TextSize = size, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 5, Parent = root })
	local ask = make("TextButton", { Name = "ShowMe", Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 2), Size = UDim2.fromOffset(112, 44), Visible = false, ZIndex = 4, Parent = root },
		make("TextLabel", { Name = "Says", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = look.good, Text = SHOW, FontFace = look.face, TextSize = size * 0.92, TextColor3 = look.paper, ZIndex = 5 }, Look.round(0.5), make("UIStroke", { Thickness = look.outline, Color = look.ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })))
	local self = setmetatable({ view = view, look = look, o = o, root = root, plate = plate, words = words, count = count, pop = pop, ask = ask, size = size, wide = Look.ruler(view, look), checks = 0, over = nil :: number? }, Goal) :: any
	self.touch = Look.touch(root, 6)
	self.links = { self.touch.Activated:Connect(function() o.tapped() end), ask.Activated:Connect(function() o.tapped() end) }
	return self
end
local function amount(goal: any): string
	if not goal.count then
		return ""
	end
	local have, of = goal.count()
	return if of then `{math.min(have, of)}/{of}` else tostring(have)
end
local function lay(self: any, tick: boolean?)
	local goal = self.goal
	local n = if tick then "\u{2713}" else amount(goal)
	local h = math.ceil(self.size * 1.2 + 16)
	if goal.picture ~= self.got then
		if self.icon then
			self.icon:Destroy()
		end
		self.got, self.icon = goal.picture, Look.picture(goal.picture)
		if self.icon then
			self.icon.Name, self.icon.ZIndex, self.icon.Parent = "Picture", 5, self.root
		end
	end
	local left = if self.icon then h + 6 else 16
	if self.icon then
		self.icon.Position, self.icon.Size = UDim2.new(0, 8, 0.5, 5 - h / 2), UDim2.fromOffset(h - 10, h - 10)
	end
	local w = left + self.wide(string.gsub(Wording.read(goal.words, self.look.read), "[{}]", "") :: any, self.size) + (if n == "" then 0 else self.wide(n, self.size) + 12) + 16
	self.root.Size, self.plate.Size = UDim2.fromOffset(w, math.max(44, h)), UDim2.fromOffset(w, h)
	self.words.Text, self.words.Position, self.words.Size = Look.rich(Wording.read(goal.words, self.look.read), self.look), UDim2.fromOffset(left, 0), UDim2.new(1, -left, 1, 0)
	self.words.TextXAlignment = Enum.TextXAlignment.Left
	self.count.Text, self.count.Size = n, UDim2.new(1, -16, 1, 0)
	if self.shown and self.shown ~= n then -- one more: it hops
		self.pop.Scale = 1.15
	end
	self.shown = n
	self.w, self.h = w, math.max(44, h)
end
local function place(self: any) -- down from its place until nothing lies under it
	local size, at = self.view.AbsoluteSize, self.look.goalAt
	local x, y = at.X.Scale * size.X + at.X.Offset, at.Y.Scale * size.Y + at.Y.Offset
	local top, taken = y, self.o.taken()
	for _ = 1, 20 do
		local free = true
		for _, b in taken do
			if x - self.w / 2 < b[3] + 4 and b[1] - 4 < x + self.w / 2 and y < b[4] + 4 and b[2] - 4 < y + self.h then
				y, free = b[4] + 6, false
			end
		end
		if free then
			break
		end
	end
	local hides = self.look.crowded == "hide" -- then a gap half way down a page is no place for it either: it would lie on what the page says
	local full = y > size.Y * (if hides then 0.35 else 0.6)
	if full then -- all full: the free place that is nearest to it, else where it belongs; look.crowded = "hide": it stays away, the thing itself glows
		local least, middle = math.huge, x
		y = top
		for cy = top, size.Y - self.h - 4, 12 do
			for cx = self.w / 2 + 6, size.X - self.w / 2 - 6, 12 do
				local far = math.abs(cx - middle) + (cy - top)
				if far < least and Places.free({ cx - self.w / 2, cy, cx + self.w / 2, cy + self.h }, taken, 4) then
					least, x, y = far, cx, cy
				end
			end
		end
	end
	self.root.Position = UDim2.fromOffset(x, y)
	local clear = not (full and hides) -- the button that it speaks of hangs right there (Host.apart): then the card is not needed
	for _, b in if self.o.apart then self.o.apart() else {} do
		clear = clear and not (x - self.w / 2 < b[3] and b[1] < x + self.w / 2 and y < b[4] and b[2] < y + self.h)
	end
	self.root.Visible = clear
end
function Goal.strip(self: any): number -- down to there the top of the screen is his (0: no card is there)
	return if self.goal and self.root.Visible then self.root.AbsolutePosition.Y + self.root.AbsoluteSize.Y else 0
end
function Goal.show(self: any, goal: any?)
	if goal == self.goal and not self.over then
		return
	end
	self.goal, self.over, self.shown = goal, nil, nil
	self.root.Visible, self.ask.Visible = goal ~= nil, false
	self.words.TextColor3 = self.look.ink
	if goal then
		lay(self)
		place(self)
		self.pop.Scale = 0.4
	end
end
function Goal.offer(self: any, on: boolean)
	self.ask.Visible = on and self.goal ~= nil
end
function Goal.done(self: any)
	if self.goal and not self.over then
		self.over = 0.8
		self.ask.Visible = false
		lay(self, true)
		self.words.TextColor3 = self.look.good
		self.pop.Scale = 1.2
	end
end
function Goal.step(self: any, dt: number)
	if not self.goal then
		return
	end
	local calm = self.o.calm()
	self.checks -= dt
	if self.over then
		self.over -= dt
		if self.over <= 0 then
			self:show(nil)
			return
		end
	elseif self.checks <= 0 then
		self.checks = 0.25
		if amount(self.goal) ~= self.shown then
			lay(self)
		end
		place(self)
	end
	self.pop.Scale = if calm then 1 else self.pop.Scale + (1 - self.pop.Scale) * math.min(1, dt * 12)
end
function Goal.destroy(self: any)
	for _, link in self.links do
		link:Disconnect()
	end
	self.root:Destroy()
end
return Goal
