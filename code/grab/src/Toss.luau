--!strict
-- Toss.luau: somebody hangs on a finger, is thrown, falls, bounces, lands and gets up. Only numbers, no Roblox. Nobody is ever hurt.
--   * No physics engine: the same start gives the same flight on every device, so one small message is enough to show it to others.
--   * Heights are of the feet. While held, x y z is the point above the head, and ox oz is how far the feet swing out from under it.
--
--   local body = Toss.take(x, y, z, 3)                 x, z where they stand, 3 studs tall
--   Toss.pull(body, fx, fy, fz, dt)                    every frame while held: where the finger wants the point above the head
--   Toss.let(body)                                     the finger has gone: they fly with the finger's speed
--   local what = Toss.step(body, dt, floor)            every frame. floor(x, z) -> height, kind. what: nil, "bounce", "landed" (kind tells on what), "up"
local Toss = {}
Toss.GRAVITY = 60 -- studs / s²: snappier than the real thing
Toss.HANG = 1.05 -- length of the pendulum, in their own heights
Toss.FAST, Toss.UP, Toss.SHARE = 26, 20, 0.75 -- the fastest throw along and up (studs a second); how much of the finger's speed counts
Toss.STIFF, Toss.SLACK, Toss.LAG, Toss.OUT = 85, 5.5, 0.13, 0.95 -- pendulum: spring, damping, seconds the feet stay behind, farthest swing (in heights)
Toss.BOUNCES, Toss.SPRING, Toss.LEAST, Toss.DRAG = 2, 0.42, 9, 0.55 -- bounces; speed kept upwards; so fast down at least for a bounce; speed kept along
Toss.STAND = 1.1 -- seconds to get up

export type Body = {
	phase: string, t: number, tall: number, -- "held", "fly", "up" (getting up), "done"
	x: number, y: number, z: number, vx: number, vy: number, vz: number,
	ox: number, oz: number, wx: number, wz: number, spin: number, bounces: number,
}

function Toss.take(x: number, y: number, z: number, tall: number): Body
	return { phase = "held", t = 0, tall = tall, x = x, y = y + tall * Toss.HANG, z = z, vx = 0, vy = 0, vz = 0, ox = 0, oz = 0, wx = 0, wz = 0, spin = 0, bounces = 0 }
end

-- One flight, made from a message of another device.
function Toss.fly(x: number, y: number, z: number, vx: number, vy: number, vz: number, tall: number): Body
	local body = Toss.take(x, y - tall * Toss.HANG, z, tall)
	body.phase, body.vx, body.vy, body.vz = "fly", vx, vy, vz
	return body
end

function Toss.pull(b: Body, x: number, y: number, z: number, dt: number)
	if b.phase ~= "held" or dt <= 0 then
		return
	end
	local near = 1 - math.exp(-28 * dt)
	local nx, ny, nz = b.x + (x - b.x) * near, b.y + (y - b.y) * near, b.z + (z - b.z) * near
	local soft = 1 - math.exp(-14 * dt) -- the last tenth of a second counts, not one jump of the mouse
	b.vx += ((nx - b.x) / dt - b.vx) * soft
	b.vy += ((ny - b.y) / dt - b.vy) * soft
	b.vz += ((nz - b.z) / dt - b.vz) * soft
	b.x, b.y, b.z = nx, ny, nz
	-- the feet swing: a damped spring towards "a little behind"
	local most, goalX, goalZ = Toss.OUT * b.tall, -b.vx * Toss.LAG, -b.vz * Toss.LAG
	local much = math.sqrt(goalX * goalX + goalZ * goalZ)
	if much > most then
		goalX, goalZ = goalX * most / much, goalZ * most / much
	end
	for _ = 1, 2 do -- two small steps stay steady at 15 frames a second
		local h = math.min(dt, 0.1) / 2
		b.wx += ((goalX - b.ox) * Toss.STIFF - b.wx * Toss.SLACK) * h
		b.wz += ((goalZ - b.oz) * Toss.STIFF - b.wz * Toss.SLACK) * h
		b.ox += b.wx * h
		b.oz += b.wz * h
	end
	local out = math.sqrt(b.ox * b.ox + b.oz * b.oz)
	if out > most * 1.3 then
		b.ox, b.oz = b.ox * most * 1.3 / out, b.oz * most * 1.3 / out
	end
end

function Toss.let(b: Body)
	if b.phase ~= "held" then
		return
	end
	local vx, vz = b.vx * Toss.SHARE, b.vz * Toss.SHARE
	local along = math.sqrt(vx * vx + vz * vz)
	if along > Toss.FAST then
		vx, vz = vx * Toss.FAST / along, vz * Toss.FAST / along
	end
	b.vx, b.vz, b.vy = vx, vz, math.clamp(b.vy * Toss.SHARE, -Toss.UP, Toss.UP)
	-- from here on x y z are the feet
	b.x, b.y, b.z = b.x + b.ox, b.y - math.sqrt(math.max(0, (Toss.HANG * b.tall) ^ 2 - b.ox ^ 2 - b.oz ^ 2)), b.z + b.oz
	b.ox, b.oz, b.phase, b.t = 0, 0, "fly", 0
end

function Toss.step(b: Body, dt: number, floor: (number, number) -> (number, string?)): (string?, string?)
	b.t += dt
	if b.phase == "up" then
		if b.t >= Toss.STAND then
			b.phase = "done"
			return "up", nil
		end
		return nil, nil
	elseif b.phase ~= "fly" then
		return nil, nil
	end
	local left = math.min(dt, 0.25)
	while left > 0 do -- small steps: the same landing whatever the frame rate, near enough
		local h = math.min(left, 1 / 60)
		left -= h
		b.vy -= Toss.GRAVITY * h
		b.x, b.y, b.z = b.x + b.vx * h, b.y + b.vy * h, b.z + b.vz * h
		b.spin += math.sqrt(b.vx * b.vx + b.vz * b.vz) * h * 0.35
		local ground, kind = floor(b.x, b.z)
		if b.y <= ground and b.vy <= 0 then
			b.y = ground
			if b.bounces < Toss.BOUNCES and -b.vy > Toss.LEAST then
				b.bounces += 1
				b.vx, b.vy, b.vz = b.vx * Toss.DRAG, -b.vy * Toss.SPRING, b.vz * Toss.DRAG
				return "bounce", kind
			end
			b.vx, b.vy, b.vz, b.spin, b.phase, b.t = 0, 0, 0, 0, "up", 0
			return "landed", kind
		end
	end
	return nil, nil
end

return Toss
