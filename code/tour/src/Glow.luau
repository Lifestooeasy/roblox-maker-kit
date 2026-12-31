--!strict
-- Glow.luau: the thing that is meant. A button on the screen: a ring of light just outside of its edge breathes slowly, now and then a streak of light runs over it. A thing in the world: its edge glows; a mere place: a ring of light on the ground. No arrow, no hand, and nothing of the game itself is changed.
--   local glow = Glow.new(view, look, { calm = () -> boolean })     view: a Frame over the whole screen, over the game's buttons; it lets every tap through
--     glow:at(target?)     { ui = GuiObject } or { world = Vector3 | Instance | function } (what a step's at() gives), or nil: nothing glows      glow:flash()  once, strongly      glow:shade(on)  the rest of the screen is a little darker (for whoever is stuck)      glow:step(dt)      glow:destroy()
local Look, Motion, Ground = require("./Look"), require("./Motion"), require("./Ground")
local make = Look.make
local BREATH, SHINE, RUN = 1.1, 3, 0.55 -- seconds: one breath, from streak to streak, the streak itself
local RINGS = { { 2, 3, 0.05 }, { 6, 5, 0.55 }, { 12, 8, 0.8 } } -- pixels from the edge, how wide, how clear: the ring and its light
local SHADE = 0.55 -- how clear the dark is
local SHADES = 4 -- seconds: then it is light again, the ring stays. Whoever would rather walk about does not walk in the dark
local Glow = {}
Glow.__index = Glow

function Glow.new(view: any, look: any, o: any): any
	return setmetatable({ view = view, look = look, o = o, t = 0, more = 0, dark = 0, shaded = false, clear = 1 }, Glow)
end
local function corner(o: any, w: number, h: number): number -- how round the button is, in pixels
	local c = o:FindFirstChildOfClass("UICorner")
	return if c then math.min(math.min(w, h) / 2, c.CornerRadius.Scale * math.min(w, h) + c.CornerRadius.Offset) else 4
end
local function clear(self: any)
	for _, name in { "rings", "streak", "edge", "spot" } do
		if self[name] then
			self[name]:Destroy()
			self[name] = nil
		end
	end
	self.strokes = nil
end
local function screen(self: any)
	local look = self.look
	self.rings = make("Frame", { Name = "Ring", Size = UDim2.fromScale(1, 1), Parent = self.view })
	self.strokes = {}
	for i, r in RINGS do
		local round = make("UICorner", {})
		local stroke = make("UIStroke", { Thickness = r[2], Color = look.glow, Transparency = 1 })
		local frame = make("Frame", { Name = "R" .. i, Parent = self.rings }, round, stroke)
		self.strokes[i] = { frame = frame, round = round, stroke = stroke, off = r[1], clear = r[3] }
	end
	local shine = make("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 1), NumberSequenceKeypoint.new(0.5, 0.35), NumberSequenceKeypoint.new(0.6, 1), NumberSequenceKeypoint.new(1, 1) }) })
	self.shine, self.shineRound = shine, make("UICorner", {})
	self.streak = make("Frame", { Name = "Streak", BackgroundColor3 = look.shine, Visible = false, Parent = self.view }, shine, self.shineRound)
end
local function world(self: any, thing: any)
	if typeof(thing) == "Instance" and (thing:IsA("Model") or thing:IsA("BasePart")) then
		self.edge = make("Highlight", { Name = "TourGlow", Adornee = thing, FillColor = self.look.glow, OutlineColor = self.look.glow, FillTransparency = 1, OutlineTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded, Parent = self.view })
	else
		local part = make("Part", { Name = "TourSpot", Size = Vector3.new(9, 0.1, 9), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Parent = workspace })
		local gui = make("SurfaceGui", { Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 24, LightInfluence = 0, Brightness = 1.4, Parent = part })
		self.spot, self.strokes = part, {}
		for i, share in { 0.62, 0.74, 0.88 } do
			local stroke = make("UIStroke", { Thickness = 5 + i * 4, Color = self.look.glow, Transparency = 1 })
			make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(share, share), Parent = gui }, Look.round(1), stroke)
			self.strokes[i] = { stroke = stroke, clear = RINGS[i][3] }
		end
	end
end
function Glow.at(self: any, target: any?)
	local ui, thing = target and target.ui, target and target.world
	if ui == self.ui and thing == self.world then
		return
	end
	clear(self)
	self.ui, self.world, self.t, self.clear = ui, thing, 0, 1
	if ui then
		screen(self)
	elseif thing then
		world(self, thing)
	end
end
function Glow.flash(self: any)
	self.more = 1
	self.t = SHINE - 0.01 -- and the streak at once
end
function Glow.shade(self: any, on: boolean)
	self.shaded, self.lasts = on, SHADES
end
local function shades(self: any, dt: number, box: { number }?)
	self.dark += ((if Motion.wanes(self, dt) and box then 1 else 0) - self.dark) * math.min(1, dt * 6)
	if self.dark < 0.02 then
		if self.veil then
			self.veil:Destroy()
			self.veil = nil
		end
		return
	end
	self.veil = self.veil or make("Frame", { Name = "Shade", Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = self.view })
	local size, e = self.view.AbsoluteSize, 10
	local b = box or self.last or { 0, 0, 0, 0 }
	self.last = b
	local l, t, r, d = b[1] - e, b[2] - e, b[3] + e, b[4] + e
	for i, one in { { -200, -200, size.X + 400, t + 200 }, { -200, d, size.X + 400, size.Y - d + 200 }, { -200, t, l + 200, d - t }, { r, t, size.X - r + 200, d - t } } do -- four pieces round it
		local f = self.veil:FindFirstChild(tostring(i)) or make("Frame", { Name = tostring(i), BackgroundColor3 = self.look.ink, Parent = self.veil })
		f.Position, f.Size, f.BackgroundTransparency = UDim2.fromOffset(one[1], one[2]), UDim2.fromOffset(math.max(0, one[3]), math.max(0, one[4])), 1 - (1 - SHADE) * self.dark
	end
end
function Glow.step(self: any, dt: number)
	local calm = self.o.calm()
	self.t += dt
	self.more = math.max(0, self.more - dt * 1.6)
	local box = if self.ui then Look.box(self.ui, self.view.AbsolutePosition) else nil
	shades(self, dt, box)
	local shown = self.world ~= nil or box ~= nil
	self.clear += ((if shown then 0 else 1) - self.clear) * math.min(1, dt * 9)
	local b = if calm then 0.6 else Motion.breath(self.t, BREATH)
	if self.strokes then
		for _, s in self.strokes do
			s.stroke.Transparency = 1 - (1 - self.clear) * (1 - s.clear) * math.min(1, 0.5 + 0.5 * b + self.more)
		end
	end
	if self.rings then
		self.rings.Visible = shown
		if box then
			local w, h = box[3] - box[1], box[4] - box[2]
			local round, out = corner(self.ui, w, h), (if calm then 0 else b * 3) + self.more * 10
			for _, s in self.strokes do
				local off = s.off + out
				s.frame.Position, s.frame.Size = UDim2.fromOffset(box[1] - off, box[2] - off), UDim2.fromOffset(w + 2 * off, h + 2 * off)
				s.round.CornerRadius = UDim.new(0, round + off)
			end
			local u = (self.t % SHINE) / RUN
			self.streak.Visible = not calm and self.t > SHINE * 0.5 and u < 1
			self.streak.Position, self.streak.Size, self.shineRound.CornerRadius = UDim2.fromOffset(box[1], box[2]), UDim2.fromOffset(w, h), UDim.new(0, round)
			self.shine.Offset = Vector2.new(-0.9 + 1.8 * u, 0)
		else
			self.streak.Visible = false
		end
	elseif self.edge then
		self.edge.OutlineTransparency, self.edge.FillTransparency = 1 - (1 - self.clear) * (0.55 + 0.45 * b), 1 - (1 - self.clear) * (0.06 + 0.12 * b + 0.3 * self.more)
	elseif self.spot then
		local at = Ground.spot(self.world)
		if at then
			local size = if calm then 1 else 0.94 + 0.1 * b
			self.spot.Size, self.spot.CFrame = Vector3.new(9 * size, 0.1, 9 * size), CFrame.new(at + Vector3.new(0, 0.06, 0))
		end
	end
end
function Glow.destroy(self: any)
	clear(self)
	if self.veil then
		self.veil:Destroy()
		self.veil = nil
	end
end
return Glow
