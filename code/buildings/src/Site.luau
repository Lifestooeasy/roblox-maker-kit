--!strict
-- Site.luau: something is built. A building site for a moment (posts, planks that go up one after another, dust), then the building comes up out of the ground with a small bounce, and its lights go on.
-- For the device. It makes about 40 small parts and takes them away again; the building's own parts must be anchored and stand where they will stand.
--   task.spawn(Site.play, { parts = { house }, at = CFrame.new(x, 0, z), wide = 8, deep = 6, tall = 9, parent = workspace,
--                           alive = function() return house.Parent ~= nil end, done = function() end })
--   alive() false: the site goes, and nothing more is called. It takes its time: call it in a thread of its own.      weak = true: less dust, for a slow device
--   Site.pose(t) -> up, planks      the sums alone: how much of the building is out of the ground (0 to 1, a little more in the bounce), how many planks hang
local Site = { BUILD = 1, UP = 0.9, PLANKS = 6 } -- seconds, seconds, planks
local WOOD, POST, DUST = Color3.fromHex("C48A4C"), Color3.fromHex("A56B4E"), Color3.fromHex("E8D9C0")

export type Job = { parts: { BasePart }, at: CFrame, wide: number, deep: number, tall: number, parent: Instance, alive: (() -> boolean)?, done: (() -> ())?, weak: boolean? }

function Site.pose(t: number): (number, number)
	local u = math.clamp((t - Site.BUILD) / Site.UP, 0, 1)
	local v = u - 1
	local up = if u == 0 then 0 else 1 + 2.2 * v * v * v + 1.2 * v * v
	if u > 0.5 then -- the site comes down as the building passes it
		return up, math.max(0, Site.PLANKS - math.floor((u - 0.5) / 0.05))
	end
	return up, math.clamp(math.floor(t * 8 / Site.BUILD) + 1, 0, Site.PLANKS)
end

function Site.play(job: Job)
	local made: { BasePart } = {}
	local function block(size: Vector3, at: CFrame, colour: Color3, clear: number, ball: boolean?): Part
		local p = Instance.new("Part")
		p.Name, p.Shape, p.Size, p.CFrame = "Site", if ball then Enum.PartType.Ball else Enum.PartType.Block, size, job.at * at
		p.Color, p.Material, p.Transparency = colour, Enum.Material.SmoothPlastic, clear
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Parent = job.parent
		table.insert(made, p)
		return p
	end
	local stood, lit = {} :: { CFrame }, {} :: { [BasePart]: number }
	for i, p in job.parts do
		stood[i] = p.CFrame
		if p.Material == Enum.Material.Neon then -- lights are off until it stands
			lit[p], p.Transparency = p.Transparency, 1
		end
	end
	local function lift(y: number)
		for i, p in job.parts do
			p.CFrame = stood[i] + Vector3.new(0, y, 0)
		end
	end
	local function finish()
		for _, p in made do
			p:Destroy()
		end
		lift(0)
		for p, clear in lit do
			p.Transparency = clear
		end
	end

	local high = math.min(job.tall * 0.6, 8)
	for x = -1, 1, 2 do
		for z = -1, 1, 2 do
			block(Vector3.new(0.5, high, 0.5), CFrame.new(x * job.wide / 2, high / 2, z * job.deep / 2), POST, 0)
		end
	end
	local planks: { Part } = {}
	for i = 1, Site.PLANKS do
		local at = CFrame.new(0, high * i / (Site.PLANKS + 1), (if i % 2 == 0 then -1 else 1) * job.deep / 2) * CFrame.Angles(0, 0, math.rad(if i % 3 == 0 then 7 else -4))
		planks[i] = block(Vector3.new(job.wide + 0.6, 0.5, 0.35), at, WOOD, 1)
	end
	local dust: { { part: Part, from: CFrame, way: Vector3, at: number } } = {}
	local function puff(n: number, t: number)
		for i = 1, if job.weak then math.ceil(n / 3) else n do
			local a = i * 2.4 + t * 5
			local from = CFrame.new(math.sin(a) * job.wide * 0.43, 0.6, math.cos(a) * job.deep * 0.43)
			table.insert(dust, { part = block(Vector3.new(1.2, 1.2, 1.2), from, DUST, 0.25, true), from = from, way = Vector3.new(math.sin(a) * 3, 2.5, math.cos(a) * 3), at = t })
		end
	end

	local t, puffs, landed = 0, 0, false
	while t < Site.BUILD + Site.UP do
		if job.alive and not job.alive() then
			return finish()
		end
		local up, hang = Site.pose(t)
		lift(-job.tall * (1 - up))
		for i, p in planks do
			p.Transparency = if i <= hang then 0 else 1
		end
		if t < Site.BUILD and t >= puffs * 0.3 then
			puffs += 1
			puff(5, t)
		elseif up >= 1 and not landed then
			landed = true
			puff(9, t)
		end
		for _, d in dust do
			local age = math.min((t - d.at) / 0.7, 1)
			local size = 1.2 + 2.2 * age
			d.part.Size, d.part.CFrame, d.part.Transparency = Vector3.new(size, size, size), job.at * (d.from + d.way * age), 0.25 + 0.75 * age
		end
		t += task.wait()
	end
	finish()
	if job.done then
		job.done()
	end
end

return Site
