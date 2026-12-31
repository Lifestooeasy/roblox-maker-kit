--!strict
-- Puppet.luau: the stand-in: a round little fellow with a hat, drawn out of a few frames, so that the whole kit runs without one uploaded picture. All in shares of its box: it is as sharp on a phone as in the world.
--   local puppet = Puppet.new(parent, colours?)     fills its parent, feet on the lower edge     colours: { body, belly, hat, band, ink, cheek }
--   puppet:pose(motion, t, left)     idle talk look run wave cheer shock sign sit; every other one looks like idle; left: looks to the left
-- He is symmetrical but for his face, his legs and the arm that waves: those are moved here. Squash, bob and lean come from Sprite, as for painted figures.
local Look = require("./Look")
local make, round = Look.make, Look.round
local hex = Color3.fromHex
local COLOURS = { body = hex("35C2B4"), belly = hex("B8F3E8"), hat = hex("FFB627"), band = hex("E4572E"), ink = hex("1B1F45"), cheek = hex("FF9E9E") }
local EDGE = 0.02 -- the outline, a share of the box
local BLINK = { 2.6, 0.12 } -- seconds between two, and how long
local Puppet = {}
Puppet.__index = Puppet

local function piece(parent: any, name: string, x: number, y: number, w: number, h: number, colour: Color3, ink: Color3?, z: number, corner: number?): any -- x, y: its middle. With an edge it is a dark one with a smaller one in it: a UIStroke would not grow with the box
	local o = make("Frame", { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, h), BackgroundColor3 = ink or colour, ZIndex = z, Parent = parent }, round(corner or 1))
	if ink then
		make("Frame", { Name = "In", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1 - 2 * EDGE / w, 1 - 2 * EDGE / h), BackgroundColor3 = colour, ZIndex = z, Parent = o }, round(corner or 1))
	end
	return o
end
function Puppet.new(parent: Instance, colours: any?): any
	local c: any = table.clone(COLOURS)
	for k, v in colours or {} :: any do
		c[k] = v
	end
	local all = make("Frame", { Name = "Puppet", Size = UDim2.fromScale(1, 1), Parent = parent })
	local self = { all = all, legs = {}, arms = {}, eyes = {}, pupils = {} } :: any
	for i, side in { -1, 1 } do
		self.legs[i] = piece(all, "Leg", 0.5 + side * 0.13, 0.945, 0.2, 0.11, c.band, c.ink, 1)
		self.arms[i] = piece(all, "Arm", 0.5 + side * 0.33, 0.66, 0.13, 0.27, c.body, c.ink, 4)
	end
	piece(all, "Body", 0.5, 0.61, 0.7, 0.66, c.body, c.ink, 2)
	self.belly = piece(all, "Belly", 0.5, 0.79, 0.4, 0.24, c.belly, nil, 3)
	local face = make("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1), ZIndex = 5, Parent = all })
	self.face = face
	for i, side in { -1, 1 } do
		piece(face, "Cheek", 0.5 + side * 0.23, 0.65, 0.09, 0.055, c.cheek, nil, 5)
		self.eyes[i] = piece(face, "Eye", 0.5 + side * 0.105, 0.54, 0.17, 0.2, hex("FFFFFF"), c.ink, 6)
		self.pupils[i] = piece(face, "Pupil", 0.5 + side * 0.1, 0.55, 0.078, 0.1, c.ink, nil, 7)
		piece(self.pupils[i], "Light", 0.65, 0.28, 0.36, 0.34, hex("FFFFFF"), nil, 8)
	end
	self.mouth = piece(face, "Mouth", 0.5, 0.685, 0.13, 0.03, c.ink, nil, 6)
	self.smile = piece(face, "Smile", 0.5, 0.668, 0.17, 0.1, c.ink, nil, 5) -- a round with another one over it: what is left is the smile
	piece(self.smile, "Skin", 0.5, 0.22, 1.16, 1.02, c.body, nil, 5)
	piece(self.mouth, "Tongue", 0.5, 0.78, 0.6, 0.45, c.cheek, nil, 7)
	local hat = make("Frame", { Name = "Hat", Size = UDim2.fromScale(1, 1), ZIndex = 9, Parent = all })
	self.hat = hat
	piece(hat, "Top", 0.5, 0.215, 0.4, 0.3, c.hat, c.ink, 9, 0.42)
	piece(hat, "Band", 0.5, 0.305, 0.36, 0.06, c.band, nil, 10, 0)
	piece(hat, "Brim", 0.5, 0.355, 0.66, 0.085, c.hat, c.ink, 11)
	return setmetatable(self, Puppet)
end
local function put(o: any, x: number, y: number, turn: number?)
	o.Position = UDim2.fromScale(x, y)
	if turn then
		o.Rotation = turn
	end
end
function Puppet.pose(self: any, motion: string, t: number, left: boolean?)
	local dir = if left then -1 else 1
	local shift, up, mouth, wide, open = 0, 0, 0.03, 0.13, 1 -- the face to the side, the pupils up, the mouth, the eyes
	local a, b = 16, -16 -- the arms: degrees, left and right
	local ay, by = 0.66, 0.66
	local stride = 0
	if motion == "talk" then
		mouth, wide = 0.035 + 0.075 * math.abs(math.sin(t * 11)), 0.12
		b = -16 - 22 * math.abs(math.sin(t * 4))
	elseif motion == "look" then
		shift, up = 1, -0.01
	elseif motion == "run" then
		shift, mouth, stride = 1.1, 0.07, math.sin(t * 16)
		a, b = 16 + stride * 40, -16 + stride * 40
	elseif motion == "wave" then
		mouth, by = 0.09, 0.47
		b = -150 + math.sin(t * 11) * 24
	elseif motion == "cheer" then
		mouth, ay, by = 0.11, 0.45, 0.45
		a, b = 148 + math.sin(t * 14) * 12, -148 + math.sin(t * 14) * 12
	elseif motion == "shock" then
		mouth, wide, open, a, b = 0.12, 0.1, 1.18, 60, -60
	elseif motion == "sign" then
		mouth, ay, by, a, b = 0.06, 0.74, 0.74, -40, 40
	elseif motion == "sit" then
		open, up = 0.72, -0.012
	end
	if t % BLINK[1] > BLINK[1] - BLINK[2] and motion ~= "shock" then
		open = 0.12
	end
	if dir < 0 then -- the arm that does something is on the other side
		a, b, ay, by = -b, -a, by, ay
	end
	put(self.face, dir * shift * 0.05, 0)
	put(self.hat, dir * shift * 0.015, 0, dir * shift * 3)
	put(self.belly, 0.5 + dir * shift * 0.03, 0.79)
	for i, side in { -1, 1 } do
		self.eyes[i].Size = UDim2.fromScale(0.17, 0.2 * open)
		self.pupils[i].Size = UDim2.fromScale(0.078, 0.1 * math.min(1, open))
		put(self.pupils[i], 0.5 + side * 0.1 + dir * shift * 0.034, 0.55 + up)
		local step = if i == 1 then stride else -stride
		put(self.legs[i], 0.5 + side * 0.13 + step * 0.07, 0.945 - math.max(0, step) * 0.05, step * -20)
	end
	put(self.arms[1], 0.17, ay, a)
	put(self.arms[2], 0.83, by, b)
	self.mouth.Size = UDim2.fromScale(wide, mouth)
	self.mouth.Tongue.Visible = mouth > 0.06
	self.mouth.Visible, self.smile.Visible = mouth > 0.03, mouth <= 0.03
end
return Puppet
