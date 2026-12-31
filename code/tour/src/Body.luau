--!strict
-- Body.luau: a guide with a REAL BODY instead of pictures: the game makes him (its own creatures, a rig) and plays the motions; the kit says when, where and which way. Sprite holds him, so
-- Actor, Seat, Walker and Lead know no difference. Pure sums here, no Roblox.
--   figure.body = { view = (parent: Frame) -> doll, model = (folder) -> doll, high = studs in the world, or () -> studs }     view: he in a small ViewportFrame that fills the parent, feet on its lower edge
--   doll: { pose = (doll, o) -> (), destroy = (doll) -> (), show = (doll, on) -> ()?, ready = (doll) -> boolean? }     both functions may yield; ready: false as long as he is still being made
--   o, the same table in every frame: { dt, motion, t (seconds since it began), mouth (0 shut to 1), yaw (radians, 0: his face along -Z; in the view the camera stands there), wide, tall (squash, shares), roll (degrees),
--       size (he pops up: 0.25 to 1), air (off the ground: he hops), calm;   in the world also: at (his feet), up (studs he is over them), pace (studs a second), eye (whoever he leads) }
--   Body.yaw(place, side, motion) -> the way he should look      Body.turn(yaw, want, dt, calm?) -> a little nearer to it, the short way round      Body.high(figure, other) -> studs
-- CHEAP: he is made when he comes, hidden when he goes, and Body.KEEPS seconds later there is nothing left of him.
local Body = {
	KEEPS = 12, -- seconds that he is kept after he has gone: between two steps he is back soon
	MOST = 3, -- seconds, at the most, that everything waits until he is made
	OWN = { idle = true, talk = true, look = true, run = true, slide = true, sit = true, sleep = true, hungry = true } :: { [string]: boolean }, -- here his own body moves; the kit adds no bob
}
local TURNS = 9 -- how fast he turns round
local ASIDE = { look = 40, run = 48, slide = 48, sign = 0, wave = 6, cheer = 8 } :: { [string]: number } -- degrees that he is turned to the side in the view

function Body.yaw(place: any, side: string, motion: string): number
	if place then
		local x, z = place.toward.X - place.at.X, place.toward.Z - place.at.Z
		return if x * x + z * z < 0.01 then place.last or 0 else math.atan2(-x, -z)
	end
	return math.rad(ASIDE[motion] or 16) * (if side == "left" then -1 else 1)
end
function Body.turn(yaw: number, want: number, dt: number, calm: boolean?): number
	local d = (want - yaw + math.pi) % (2 * math.pi) - math.pi
	return yaw + d * (if calm then 1 else math.min(1, dt * TURNS))
end
function Body.high(figure: any, other: number): number
	local high = figure.body and figure.body.high
	return if type(high) == "function" then high() else high or other
end
return Body
