--!strict
-- Motion.luau: how he moves, in numbers: everything that makes a flat picture feel alive. Pure, no Roblox; t in seconds.
--   Motion.MOVES[name](t) -> wide, tall, up, turn     what is added to the pictures: wider and higher (shares), off the ground (share of his height), degrees
--   Motion.leap(t, long?) -> along, up, flat, turn, done     one arc from here to there: along 0 to 1, up 0 to 1 (of its height), flat: squash (+) or stretch (-), turn: share of the lean into the flight
--   Motion.come(t) -> size, up, flat, done     he pops up with a small jump      Motion.go(t) -> the same, out
--   Motion.spring() -> s     s:kick(v), s:step(dt) -> x     what wobbles after a landing, a tap, a fright
--   Motion.hops(he, dt, long) -> up     a hop where he stands (Actor, Walker)
--   Motion.breath(t, period) -> 0 to 1     slow and soft
-- MADE OF: before a jump he crouches, in the air he is long, on landing he is flat and wobbles once. Nothing slides.
local Motion = { LEAP = 0.4, COME = 0.35, GO = 0.24, CROUCH = 0.07 }

local function wave(t: number, speed: number): number
	return math.sin(t * speed)
end
Motion.RISE = 0.55 -- seconds: out of the ground, and back into it
Motion.MOVES = {
	slide = function(t) -- on his belly: low, and only a little up and down
		local b = wave(t, 5)
		return 0.04, -0.04 + b * 0.02, 0, 3 + b * 3
	end,
	idle = function(t)
		local b = wave(t, 3)
		return -b * 0.015, b * 0.025, 0, wave(t, 1.1) * 0.8
	end,
	talk = function(t)
		local b = wave(t, 17)
		return -b * 0.03, b * 0.05, 0, wave(t, 5) * 2
	end,
	cheer = function(t)
		local b = math.abs(wave(t, 7))
		return 0.08 - b * 0.12, b * 0.14 - 0.08, b * 0.16, wave(t, 7) * 4
	end,
	shock = function(t)
		local b = math.max(0, 1 - t * 3)
		return -b * 0.14 + 0.02, b * 0.2, b * 0.12, wave(t, 44) * 2.5
	end,
	wave = function(t)
		local b = wave(t, 9)
		return 0, math.abs(b) * 0.03, 0, b * 7
	end,
	look = function(t) -- there it is: he leans to it, a little further now and then
		local b = 0.5 - 0.5 * math.cos(t * 2.2)
		return b * 0.02, -b * 0.015, 0, 3 + b * 3
	end,
	run = function(t) -- with pictures of running: only the hops
		local b = math.abs(wave(t, 12))
		return -b * 0.03, b * 0.04, b * 0.07, 3
	end,
	sit = function(t)
		local b = wave(t, 2)
		return 0.02 - b * 0.01, b * 0.02, 0, 0
	end,
	-- in place of pictures that a figure does not have
	lean = function(t) -- for look
		local b = 0.5 - 0.5 * math.cos(t * 2.4)
		return b * 0.05, -b * 0.03, 0, 9 + b * 5
	end,
	waddle = function(t) -- for run
		local b = wave(t, 13)
		return -math.abs(b) * 0.05, math.abs(b) * 0.07, math.abs(b) * 0.1, 6 + b * 8
	end,
} :: { [string]: (number) -> (number, number, number, number) }

local function soft(u: number): number
	return u * u * (3 - 2 * u)
end
function Motion.leap(t: number, long: number?): (number, number, number, number, boolean)
	local whole = long or Motion.LEAP
	if t < Motion.CROUCH then
		return 0, 0, soft(t / Motion.CROUCH) * 0.16, 0, false
	end
	local u = math.clamp((t - Motion.CROUCH) / (whole - Motion.CROUCH), 0, 1)
	return u * 0.7 + soft(u) * 0.3, 4 * u * (1 - u), -0.15 * math.abs(math.cos(u * math.pi)), math.cos(u * math.pi * 0.85), t >= whole
end
function Motion.come(t: number, own: string?): (number, number, number, boolean) -- own: a motion of his own (Figure: manner): he grows out of the ground
	if own then
		local u = math.clamp(t / Motion.RISE, 0, 1)
		return 1, 0, 0.8 * (1 - soft(u)) ^ 2, t >= Motion.RISE
	end
	local u = math.clamp(t / Motion.COME, 0, 1)
	return 0.25 + 0.75 * soft(math.min(1, u / 0.45)), 0.42 * 4 * u * (1 - u), -0.18 * math.abs(math.cos(u * math.pi)), t >= Motion.COME
end
function Motion.go(t: number, own: string?): (number, number, number, boolean)
	if own then
		local u = math.clamp(t / Motion.RISE, 0, 1)
		return 1 - soft(math.max(0, u * 4 - 3)), 0, 0.8 * soft(u) ^ 2, t >= Motion.RISE
	end
	if t < Motion.CROUCH then
		return 1, 0, soft(t / Motion.CROUCH) * 0.18, false
	end
	local u = math.clamp((t - Motion.CROUCH) / (Motion.GO - Motion.CROUCH), 0, 1)
	return 1 - soft(u), 0.34 * math.sin(u * math.pi * 0.7), -0.2 * (1 - u), t >= Motion.GO
end
function Motion.hops(he: any, dt: number, long: number): number -- a hop where he stands: how high just now. he.hopping = { t, high, twice }; he.sprite wobbles when he is down again
	local hop = he.hopping
	if not hop then
		return 0
	end
	hop.t += dt
	local u = math.clamp(hop.t / long, 0, 1)
	if u >= 1 then
		he.sprite:kick(3.5)
		he.hopping = if hop.twice then { t = -0.05, high = hop.high * 0.7 } else nil
	end
	return hop.high * 4 * u * (1 - u)
end
function Motion.breath(t: number, period: number): number
	return 0.5 - 0.5 * math.cos(t / period * 2 * math.pi)
end

local Spring = { STIFF = (2 * math.pi * 3.6) ^ 2, DAMP = 2 * 0.32 * 2 * math.pi * 3.6 } -- 3.6 swings a second, gone after about one and a half
Spring.__index = Spring
function Motion.spring(): any
	return setmetatable({ x = 0, v = 0 }, Spring)
end
function Spring.kick(self: any, v: number)
	self.v += v
end
function Spring.step(self: any, dt: number): number
	local left = math.min(dt, 0.1) -- after a hitch it goes on, it does not explode
	while left > 0 do
		local d = math.min(left, 1 / 120)
		self.v += (-Spring.STIFF * self.x - Spring.DAMP * self.v) * d
		self.x += self.v * d
		left -= d
	end
	return self.x
end
-- Something that is there for a while: self.shaded, self.lasts (seconds). Is it there still?
function Motion.wanes(self: any, dt: number): boolean
	self.lasts = (self.lasts or 0) - dt
	self.shaded = self.shaded == true and self.lasts > 0
	return self.shaded
end

return Motion
