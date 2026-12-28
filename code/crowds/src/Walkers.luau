--!strict
-- Walkers.luau: draws a Crowd on the player's own device (a LocalScript). No Humanoid, no physics, no animation, no ClickDetector.
--   * A person is one or two anchored parts that touch nothing. All that move in a frame are moved with one call: workspace:BulkMoveTo.
--   * Walking is a bob and a tilt, worked out from the time.
--   * Far away: every second or fourth frame. Off the screen or inside a building: not at all.
--   * Never more bodies than the budget. If the device gets slow, the budget shrinks by itself.
--   * Which one was tapped is worked out: the one closest to the line from the camera through the finger.
--
--   local walkers = Walkers.new({ crowd = crowd, parent = workspace, most = Walkers.most() })
--   RunService.RenderStepped:Connect(function(dt) crowd:step(dt) walkers:frame(dt, workspace.CurrentCamera) end)
--   local person = walkers:hit(camera:ScreenPointToRay(x, y), walkers:finger(camera, 20))
local Crowd = require("./Crowd")
local People = require("./People")
local UserInputService = game:GetService("UserInputService")
type Person = Crowd.Person

export type Limb = { part: BasePart, at: CFrame } -- at: where it sits, seen from the ground between the feet; the front is -Z
export type Body = { limbs: { Limb }, look: any, person: Person?, away: boolean, shown: number, bare: boolean? }
export type Eye = { CFrame: CFrame, FieldOfView: number, ViewportSize: Vector2 } -- a Camera, or a table like it
export type Options = {
	crowd: Crowd.Crowd, parent: Instance,
	most: number?, -- the budget (200)
	tall: number?, -- studs (3)
	floor: (number | (x: number, z: number) -> number)?, -- how high the ground is (0)
	near: number?, -- studs: up to here every frame, then every second one, from four times as far every fourth (60)
	simple: number?, -- studs: farther than this only the first limb of a body is drawn and moved (never, if not set)
	make: ((p: Person, tall: number) -> { Limb })?, -- a body of your own, one part is enough
	look: ((p: Person) -> any)?, -- bodies with the same look can be handed on from one person to another
	paint: ((limbs: { Limb }, p: Person) -> ())?, -- when a body changes its owner
}

local Walkers = {}
Walkers.__index = Walkers
Walkers.LEAST = 20 -- the budget never shrinks below
Walkers.SLOW, Walkers.FINE = 1 / 27, 1 / 29 -- seconds a frame: slower than this takes people away, faster gives them back
local AWAY = CFrame.new(0, 5000, 0) -- where bodies wait that nobody needs

export type Walkers = typeof(setmetatable({} :: {
	crowd: Crowd.Crowd, folder: Folder, most: number, now: number, tall: number, near: number, simple: number,
	floor: (number, number) -> number, make: (Person, number) -> { Limb }, look: (Person) -> any, paint: ({ Limb }, Person) -> (),
	bodies: { Body }, of: { [Person]: Body }, tick: number, choice: number, mean: number, judged: number,
	parts: { BasePart }, cframes: { CFrame }, moved: number, -- how many parts the last frame has moved
}, Walkers))

-- How many people this device should get to begin with.
function Walkers.most(): number
	return if UserInputService.PreferredInput == Enum.PreferredInput.Touch then 60 else 200
end

-- BODIES -------------------------------------------------------------------------------------------------------------------------------
local function piece(shape: Enum.PartType, size: Vector3): Part
	local part = Instance.new("Part")
	part.Name, part.Shape, part.Size = "Person", shape, size
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.Material, part.TopSurface, part.BottomSurface = Enum.Material.SmoothPlastic, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return part
end
local function twoParts(_p: Person, tall: number): { Limb } -- a shirt and a head
	return {
		{ part = piece(Enum.PartType.Block, Vector3.new(0.36, 0.6, 0.24) * tall), at = CFrame.new(0, 0.3 * tall, 0) },
		{ part = piece(Enum.PartType.Ball, Vector3.one * 0.4 * tall), at = CFrame.new(0, 0.78 * tall, 0) },
	}
end
local function shirtAndSkin(limbs: { Limb }, p: Person)
	limbs[1].part.Color = Color3.fromHex(People.SHIRTS[p.shirt])
	if limbs[2] then
		limbs[2].part.Color = Color3.fromHex(People.SKINS[p.skin])
	end
end

function Walkers.new(o: Options): Walkers
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "Crowd", o.parent
	local floor: any = o.floor or 0
	local most = o.most or 200
	return setmetatable({
		crowd = o.crowd, folder = folder, most = most, now = most, tall = o.tall or 3, near = o.near or 60, simple = o.simple or math.huge,
		floor = if type(floor) == "function" then floor else function()
			return floor
		end,
		make = o.make or twoParts, look = o.look or function()
			return 1
		end,
		paint = o.paint or (if o.make then function() end else shirtAndSkin),
		bodies = {}, of = {}, tick = 0, choice = 0, mean = 1 / 60, judged = 0, parts = {}, cframes = {}, moved = 0,
	}, Walkers) :: any
end

-- bare: far away, so only the first limb. The others are taken away once and then cost nothing.
local function put(self: Walkers, body: Body, cf: CFrame, bare: boolean?)
	for i, limb in body.limbs do
		if i == 1 or not bare then
			table.insert(self.parts, limb.part)
			table.insert(self.cframes, cf * limb.at)
		elseif not body.bare then
			table.insert(self.parts, limb.part)
			table.insert(self.cframes, AWAY)
		end
	end
	body.bare = bare == true
end
local function release(self: Walkers, body: Body)
	if body.person then
		self.of[body.person] = nil
		body.person = nil
	end
end
-- A body for this one: a free one that looks right, a new one, or, when the budget is used up, a new one in place of a free one.
local function dress(self: Walkers, p: Person)
	local look, free = self.look(p), nil :: number?
	for i, body in self.bodies do
		if not body.person then
			free = i
			if body.look == look then
				break
			end
		end
	end
	local body = if free then self.bodies[free] else nil
	if not body or body.look ~= look then
		if body and free and #self.bodies >= self.now then
			for _, limb in body.limbs do
				limb.part:Destroy()
			end
			table.remove(self.bodies, free)
		end
		local limbs = self.make(p, self.tall)
		for _, limb in limbs do
			limb.part.CFrame = AWAY
			limb.part.Parent = self.folder
		end
		body = { limbs = limbs, look = look, person = nil, away = true, shown = 0 } :: Body
		table.insert(self.bodies, body :: Body)
	end
	local mine = body :: Body
	mine.person, mine.shown = p, 0
	self.of[p] = mine
	self.paint(mine.limbs, p)
end
-- Twice a second: who gets a body. All, or those next to the camera if they are more than the budget.
local function choose(self: Walkers, eye: Vector3)
	local people = self.crowd.people
	local chosen: { [Person]: boolean } = {}
	if #people <= self.now then
		for _, p in people do
			chosen[p] = true
		end
	else
		local list = {}
		for i, p in people do
			local x, z = Crowd.where(p, self.crowd.now)
			-- who has a body already keeps it a little longer, or two at the border would take it from each other for ever
			list[i] = { p = p, far = ((x - eye.X) ^ 2 + (z - eye.Z) ^ 2) * (if self.of[p] then 0.85 else 1) }
		end
		table.sort(list, function(a, b)
			return if a.far ~= b.far then a.far < b.far else a.p.id < b.p.id
		end)
		for i = 1, self.now do
			chosen[list[i].p] = true
		end
	end
	for _, body in self.bodies do
		if body.person and not chosen[body.person] then
			release(self, body)
		end
	end
	for p in chosen do
		if not self.of[p] then
			dress(self, p)
		end
	end
	for i = #self.bodies, 1, -1 do -- the budget has shrunk
		local body = self.bodies[i]
		if #self.bodies > self.now and not body.person then
			for _, limb in body.limbs do
				limb.part:Destroy()
			end
			table.remove(self.bodies, i)
		elseif not body.person and not body.away then
			body.away = true
			put(self, body, AWAY)
		end
	end
end

-- MOVING -------------------------------------------------------------------------------------------------------------------------------
-- How somebody holds themselves: height over the ground, and pitch, yaw, roll.
function Walkers.pose(p: Person, now: number, tall: number): (number, number, number, number)
	local own = p.id * 1.7
	if p.doing == "held" then -- arms and legs everywhere
		return 0.9 * tall, 0.35 * math.sin(now * 19 + own), p.yaw + math.sin(now * 3 + own), 0.55 * math.sin(now * 26 + own)
	elseif p.doing == "fall" then
		local left = math.clamp(1 - (now - p.t0) / 0.35, 0, 1)
		return 0.9 * tall * left * left, 0, p.yaw, 0
	elseif p.doing == "sit" then
		return p.high or 0, 0, p.yaw + 0.3 * math.sin(now * 0.7 + own), 0.03 * math.sin(now * 2 + own)
	elseif now < p.cheer then
		return math.abs(math.sin(now * 9 + own)) * 0.55 * tall, 0, p.look, 0.12 * math.sin(now * 18 + own)
	elseif now > p.t0 and now < p.t1 then
		local glad = p.mood / 100
		local beat = now * (8 + 3 * glad) + own
		return math.abs(math.sin(beat)) * (0.05 + 0.1 * glad) * tall, if p.mood < 33 then -0.28 else -0.06, p.yaw, 0.13 * math.sin(beat)
	end
	local place = p.at
	if place and p.doing == "use" then -- on a bench: looks where the bench looks
		return place.high or 0, 0, (place.turn or p.yaw) + 0.2 * math.sin(now * 0.8 + own), 0.04 * math.sin(now * 2 + own)
	end
	return 0, if p.mood < 33 then -0.2 else 0, p.yaw + 0.35 * math.sin(now * 0.8 + own), 0.04 * math.sin(now * 2 + own)
end
function Walkers.cframe(self: Walkers, p: Person): CFrame
	if p.pose then -- somebody else says how they hang, fly or ride
		return p.pose
	end
	local now = self.crowd.now
	local x, z = Crowd.where(p, now)
	local y, pitch, yaw, roll = Walkers.pose(p, now, self.tall)
	return CFrame.new(x, self.floor(x, z) + y, z) * CFrame.fromOrientation(pitch, yaw, roll)
end
-- The budget follows the device: two seconds of slow frames take a quarter of the people away, a good while gives some back.
function Walkers.judge(self: Walkers, dt: number)
	self.mean += (math.min(dt, 0.2) - self.mean) * math.min(1, dt * 1.5)
	self.judged += dt
	if self.mean > Walkers.SLOW and self.judged > 2 and self.now > Walkers.LEAST then
		self.now, self.judged = math.max(math.min(Walkers.LEAST, self.most), math.floor(self.now * 0.75)), 0
	elseif self.mean < Walkers.FINE and self.judged > 12 and self.now < self.most then
		self.now, self.judged = math.min(self.most, math.ceil(self.now * 1.15)), 0
	end
end
-- Every frame, after crowd:step(dt).
function Walkers.frame(self: Walkers, dt: number, eye: Eye)
	self.tick += 1
	table.clear(self.parts)
	table.clear(self.cframes)
	self:judge(dt)
	local cf = eye.CFrame
	self.choice -= dt
	if self.choice <= 0 then
		self.choice = 0.5
		choose(self, cf.Position)
	end
	local now, near = self.crowd.now, self.near
	local ex, ey, ez = cf.X, cf.Y, cf.Z
	local look = cf.LookVector
	local lx, ly, lz = look.X, look.Y, look.Z
	-- the screen as a round cone, a little too wide: cheaper than asking the camera for each of them
	local size = eye.ViewportSize
	local up = math.tan(math.rad(eye.FieldOfView / 2))
	local wide = up * math.sqrt(1 + (size.X / math.max(1, size.Y)) ^ 2)
	for i, body in self.bodies do
		local p = body.person
		if not p then
			continue
		end
		if Crowd.hidden(p, now) then
			if not body.away then
				body.away = true
				put(self, body, AWAY)
			end
			continue
		end
		local x, z = Crowd.where(p, now)
		local dx, dy, dz = x - ex, self.floor(x, z) - ey, z - ez
		local deep = dx * lx + dy * ly + dz * lz
		local far2 = dx * dx + dy * dy + dz * dz
		local reach = deep * wide + 2 * self.tall
		if not body.away and (deep < -self.tall or far2 - deep * deep > reach * reach) then
			continue -- not on the screen: it stays where it was seen last
		end
		local every = if far2 <= near * near or p.doing == "held" then 1 elseif far2 <= near * near * 16 then 2 else 4
		if body.away or (self.tick + i) % every == 0 then
			body.away = false
			put(self, body, self:cframe(p), far2 > self.simple * self.simple)
		end
	end
	self.moved = #self.parts
	if self.moved > 0 then
		workspace:BulkMoveTo(self.parts, self.cframes, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- TAPPING ------------------------------------------------------------------------------------------------------------------------------
-- How wide a finger of so many pixels is, one stud in front of the camera. For hit().
function Walkers.finger(_self: Walkers, eye: Eye, pixels: number): number
	return pixels * 2 * math.tan(math.rad(eye.FieldOfView / 2)) / math.max(1, eye.ViewportSize.Y)
end
-- The person under the finger, or nil. ray: camera:ScreenPointToRay(x, y). Of several the one closest to the line, not the one in front.
function Walkers.hit(self: Walkers, ray: Ray, finger: number?): Person?
	local from, way = ray.Origin, ray.Direction.Unit
	local best: Person?, least = nil, 1
	for _, body in self.bodies do
		local p = body.person
		if p and not body.away then
			local x, z = Crowd.where(p, self.crowd.now)
			local d = Vector3.new(x, self.floor(x, z) + self.tall / 2, z) - from
			local deep = d:Dot(way)
			if deep > 0 then
				local beside = math.sqrt(math.max(0, d:Dot(d) - deep * deep)) / (self.tall * 0.35 + deep * (finger or 0.02))
				if beside < least then
					best, least = p, beside
				end
			end
		end
	end
	return best
end
-- Where the ray meets a level: for carrying somebody about.
function Walkers.ground(ray: Ray, height: number): Vector3?
	local y = ray.Direction.Y
	local k = if math.abs(y) > 1e-6 then (height - ray.Origin.Y) / y else -1
	return if k > 0 then ray.Origin + ray.Direction * k else nil
end
-- The part of somebody, for a bubble (BillboardGui.Adornee). nil: not to be seen just now.
function Walkers.part(self: Walkers, p: Person): BasePart?
	local body = self.of[p]
	return if body and not body.away then body.limbs[#body.limbs].part else nil
end
-- A camera that goes along with somebody: from behind and above, softly. Call it every frame with the camera's last CFrame.
function Walkers.follow(self: Walkers, p: Person, last: CFrame, dt: number, back: number?, above: number?): CFrame
	local x, z = Crowd.where(p, self.crowd.now)
	local head = Vector3.new(x, self.floor(x, z) + self.tall * 0.8, z)
	local spot = head + Vector3.new(math.sin(p.yaw), 0, math.cos(p.yaw)) * (back or 5 * self.tall) + Vector3.new(0, above or 3 * self.tall, 0)
	return last:Lerp(CFrame.lookAt(spot, head), 1 - math.exp(-3 * dt))
end
function Walkers.destroy(self: Walkers)
	self.folder:Destroy()
	table.clear(self.bodies)
	table.clear(self.of)
end

return Walkers
