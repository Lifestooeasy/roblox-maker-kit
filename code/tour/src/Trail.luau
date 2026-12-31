--!strict
-- Trail.luau: a few paw prints on the ground, from one's own feet towards the place, one after the other. Only while one has to walk and does not find it; gone when one is near.
--   local trail = Trail.new(look, { root = () -> BasePart?, calm = () -> boolean })
--     trail:to(point?, way?)      where to (nil: away); way: { Vector3 } the line they keep to       trail:step(dt)       trail:destroy()
-- They lie still on the ground at fixed places of the line; what one has passed goes out, new ones come before one. How large, how far apart and how many: Look.step; what they look like: Look.prints.
local Look, Way, Ground = require("./Look"), require("./Way"), require("./Ground")
local make = Look.make
local NEAR = 9 -- studs from the place
local FIRST, LATER = 2.5, 0.11 -- studs before one's feet; seconds between two that come
local SHAPES = { -- rounds of one print, the toes in front: middle x, y, width, height, shares of its size. A game's own print is such a list in Look.prints
	paw = { { 0.5, 0.67, 0.5, 0.4 }, { 0.17, 0.42, 0.19, 0.25 }, { 0.38, 0.2, 0.2, 0.27 }, { 0.62, 0.2, 0.2, 0.27 }, { 0.83, 0.42, 0.19, 0.25 } },
	wet = { { 0.42, 0.55, 0.62, 0.5 }, { 0.8, 0.28, 0.22, 0.2 } },
} :: { [string]: { { number } } }
local OUT = math.rad(9) -- a left foot points a little to the left, a right one to the right
local Trail = {}
Trail.__index = Trail

function Trail.new(look: any, o: any): any
	return setmetatable({ look = look, o = o, prints = {} :: { [number]: any }, spare = {} :: { any }, ground = nil :: any, next = 0, folder = nil :: any }, Trail)
end
local function draw(self: any): any -- one print, out of a few rounds
	local size = self.look.step.size
	local part = make("Part", { Name = "Print", Size = Vector3.new(size, 0.05, size), Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Parent = self.folder })
	local gui = make("SurfaceGui", { Face = Enum.NormalId.Top, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 60, LightInfluence = 0, Brightness = 1.2, Parent = part })
	local all = make("CanvasGroup", { Name = "Paw", Size = UDim2.fromScale(1, 1), GroupTransparency = 1, Parent = gui })
	local function round(x: number, y: number, w: number, h: number)
		for i, more in { 0.07, 0 } do -- a dark edge, so that it is seen on every ground
			make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w + more, h + more), BackgroundColor3 = if i == 1 then self.look.ink else self.look.print, ZIndex = i, Parent = all }, Look.round(1))
		end
	end
	local kind = self.look.prints
	for _, one in (if type(kind) == "table" then kind else SHAPES[kind] or SHAPES.paw) :: { { number } } do
		round(one[1], one[2], one[3], one[4])
	end
	return { part = part, all = all, shown = 0 }
end
function Trail.to(self: any, point: Vector3?, way: { Vector3 }?)
	self.point, self.given = point, way
	if not point then
		self.way = nil
	end
end
function Trail.step(self: any, dt: number)
	local root = self.o.root()
	local point = self.point
	local want: { [number]: boolean } = {}
	local stride, side = self.look.step.stride, self.look.step.side
	if point and root then
		if not self.folder then
			self.folder = make("Folder", { Name = "TourTrail", Parent = workspace })
			self.ground = Ground.new({ self.folder })
		end
		local me = root.Position
		if (me - point).Magnitude > NEAR then
			local s = self.way and self.way:near(me) or 0
			if not self.way or (self.end_ - point).Magnitude > 4 or not self.given and (self.way:at(s) - me).Magnitude > 7 then -- one left the line: a new one
				local points = table.clone(self.given or { me })
				table.insert(points, point)
				self.way, self.end_ = Way.new(points), point
				s = self.way:near(me)
				self.away = true
			end
			local from = math.ceil((s + FIRST) / stride)
			for i = from, from + self.look.step.most - 1 do
				if i * stride < self.way.long - 1 then
					want[i] = true
				end
			end
		end
	end
	for i, print_ in self.prints do -- those one has passed, and those of an old line
		if not want[i] or self.away then
			print_.going = true
		end
		print_.shown = math.clamp(print_.shown + (if print_.going then -dt * 4 else dt * 3.5), 0, 1)
		print_.t += dt
		local light = if self.o.calm() then 0 else 0.25 * math.max(0, math.sin(print_.t * 4 - i * 0.9)) -- a wave of light runs towards the place
		print_.all.GroupTransparency = 1 - print_.shown * (0.72 + light)
		if print_.going and print_.shown <= 0 then
			self.prints[i], print_.going = nil, nil
			print_.part.Parent = nil
			table.insert(self.spare, print_)
		end
	end
	self.next -= dt
	if self.away then
		self.away = next(self.prints) ~= nil
	elseif self.next <= 0 and self.way then
		local first = math.huge
		for i in want do
			if not self.prints[i] then
				first = math.min(first, i)
			end
		end
		if first < math.huge then
			self.next = LATER
			local print_ = table.remove(self.spare) or draw(self)
			local a, b = self.way:at(first * stride), self.way:at(first * stride + 0.5)
			local ahead = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			ahead = if ahead.Magnitude > 0.01 then ahead.Unit else Vector3.zAxis
			local foot = if first % 2 == 0 then 1 else -1 -- 1: a right one
			local at = self.ground:under(a + ahead:Cross(Vector3.yAxis) * side * foot, (root :: any).Position.Y)
			local on = at + Vector3.new(0, 0.07, 0)
			print_.part.CFrame = CFrame.lookAt(on, on + ahead) * CFrame.Angles(0, -math.pi / 2 - foot * OUT, 0) -- the upper edge of a picture on a Top lies to the left
			print_.part.Parent, print_.shown, print_.t = self.folder, 0, 0
			self.prints[first] = print_
		end
	end
end
function Trail.destroy(self: any)
	if self.folder then
		self.folder:Destroy()
		self.folder = nil
	end
	for _, print_ in self.spare do
		print_.part:Destroy()
	end
	table.clear(self.spare)
	table.clear(self.prints)
end
return Trail
