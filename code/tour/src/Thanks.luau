--!strict
-- Thanks.luau: what flies when something is done: a burst of paper, coins that fly to where one counts them, one word; and the dust under his feet when he lands. All of it on one layer, at most MOST pieces.
--   local fx = Thanks.new(view, look, { play, calm = () -> boolean, coin = () -> picture? })
--     fx:burst(x, y, big?)      fx:coins(n, x, y, tx, ty, arrived?)      n: how much is paid, at most 10 pieces fly; arrived(): the last one is there       fx:word("Nice!", x, y)      fx:puff(x, y, wide)      fx:step(dt)      fx:clear()
-- calm: no burst, no dust, the coins do not fly (arrived() comes at once); the word stands still.
local Look = require("./Look")
local make = Look.make
local MOST, FALL = 90, 900 -- pieces at one time; pixels a second, every second
local Thanks = {}
Thanks.__index = Thanks

function Thanks.new(view: Instance, look: any, o: any): any
	return setmetatable({ view = view, look = look, o = o, list = {} :: { any } }, Thanks)
end
local function add(self: any, one: any)
	if #self.list >= MOST then
		self.list[1].f:Destroy()
		table.remove(self.list, 1)
	end
	one.t = -(one.wait or 0)
	one.f.Visible = one.t >= 0
	one.f.Parent = self.view
	table.insert(self.list, one)
end
local function away(from: number, to: number): number
	return from + math.random() * (to - from)
end
function Thanks.burst(self: any, x: number, y: number, big: boolean?)
	self.o.play("burst")
	if self.o.calm() then
		return
	end
	local wet = self.look.burst == "drops"
	for i = 1, if big then 34 else 18 do
		local a, v = away(-math.pi * 0.95, -math.pi * 0.05), away(170, if big then 560 else 380)
		local c, side = self.look.confetti[1 + i % #self.look.confetti], away(6, 11)
		local f = make("Frame", { Name = "Paper", AnchorPoint = Vector2.new(0.5, 0.5), Size = if wet then UDim2.fromOffset(side * 0.8, side * (if i % 3 == 0 then 0.8 else 1.5)) else UDim2.fromOffset(side, side * (if i % 3 == 0 then 1 else 0.6)), BackgroundColor3 = c, ZIndex = 40 }, Look.round(if wet or i % 3 == 0 then 1 else 0.2))
		local spin, vx, vy = if wet then 0 else away(-600, 600), math.cos(a) * v, math.sin(a) * v
		add(self, { f = f, long = away(0.7, 1.1), at = function(t: number, u: number)
			local slow = (1 - math.exp(-2.2 * t)) / 2.2 -- the air holds it back
			f.Position = UDim2.fromOffset(x + vx * slow, y + vy * slow + FALL * 0.4 * t * t)
			f.Rotation, f.BackgroundTransparency = spin * t, math.clamp((u - 0.7) / 0.3, 0, 1)
		end })
	end
end
function Thanks.puff(self: any, x: number, y: number, wide: number)
	if self.o.calm() then
		return
	end
	for i = 1, 6 do
		local side = if i % 2 == 0 then 1 else -1
		local far, size = away(0.25, 0.6) * wide, away(0.1, 0.17) * wide
		local f = make("Frame", { Name = "Dust", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = self.look.shine, ZIndex = 8 }, Look.round(1))
		add(self, { f = f, long = away(0.28, 0.42), at = function(_: number, u: number)
			local e = 1 - (1 - u) ^ 2
			f.Position, f.Size = UDim2.fromOffset(x + side * (0.2 * wide + far * e), y - size * 0.4 - e * 5), UDim2.fromOffset(size * (0.6 + e), size * (0.6 + e))
			f.BackgroundTransparency = 0.25 + 0.75 * u
		end })
	end
end
function Thanks.coins(self: any, n: number, x: number, y: number, tx: number, ty: number, arrived: (() -> ())?)
	local many = math.clamp(math.ceil(n / 5), 3, 10)
	if self.o.calm() then
		if arrived then
			arrived()
		end
		return
	end
	for i = 1, many do
		local f = Look.picture(self.o.coin and self.o.coin()) or make("Frame", { BackgroundColor3 = self.look.glow }, Look.round(1), make("UIStroke", { Thickness = 2, Color = Color3.fromHex("B87400") }))
		f.Name, f.AnchorPoint, f.Size, f.ZIndex = "Coin", Vector2.new(0.5, 0.5), UDim2.fromOffset(20, 20), 41
		local ox, oy = away(-46, 46), away(-58, -8)
		add(self, { f = f, long = 0.62, wait = i * 0.045, at = function(_: number, u: number)
			local out = math.min(1, u / 0.35) -- first they jump out, then they are drawn in
			local jump, go = 1 - (1 - out) ^ 2, math.clamp((u - 0.3) / 0.7, 0, 1) ^ 2
			local px, py = x + ox * jump, y + oy * jump
			f.Position = UDim2.fromOffset(px + (tx - px) * go, py + (ty - py) * go)
		end, over = function()
			self.o.play("coin", 0.9 + i * 0.04)
			if i == many and arrived then
				arrived()
			end
		end })
	end
end
function Thanks.word(self: any, text: string, x: number, y: number)
	local size = self.look.big * 1.35
	local f = make("TextLabel", { Name = "Word", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(320, 48), Text = text, FontFace = self.look.face, TextSize = size, TextColor3 = self.look.shine, ZIndex = 42 },
		make("UIStroke", { Thickness = self.look.outline, Color = self.look.ink }))
	local pop = make("UIScale", { Parent = f })
	local calm = self.o.calm()
	add(self, { f = f, long = 1.1, at = function(t: number, u: number)
		pop.Scale = if calm then 1 else math.min(1, t / 0.12) * (1 + 0.25 * math.exp(-9 * t) * math.cos(t * 26))
		f.Position = UDim2.fromOffset(x, y - (if calm then 0 else 26 * (1 - (1 - u) ^ 3)))
		local gone = math.clamp((u - 0.75) / 0.25, 0, 1)
		f.TextTransparency = gone;
		(f :: any).UIStroke.Transparency = gone
	end })
end
function Thanks.step(self: any, dt: number)
	for i = #self.list, 1, -1 do
		local one = self.list[i]
		one.t += dt
		if one.t >= one.long then
			one.f:Destroy()
			table.remove(self.list, i)
			if one.over then
				one.over()
			end
		elseif one.t >= 0 then
			one.at(one.t, one.t / one.long)
			one.f.Visible = true
		end
	end
end
function Thanks.clear(self: any)
	for _, one in self.list do
		one.f:Destroy()
	end
	table.clear(self.list)
end
return Thanks
