--!strict
-- Hold.luau: a piece in the hand. No Roblox.
--   * It does not jump when the finger takes it: the piece keeps the place it had under the finger.
--   * On the grid it does not flicker between two cells: it moves on only when the finger is clearly over the next one.
--   * Turning: one tap starts it turning, the next tap stops it at the next step. No button to hold down.
--   * Near a street it turns its front to the street and stands straight along it.
--
--   local hold = Hold.new(x, z, turn, fingerX, fingerZ)           fingerX, fingerZ: where the finger meets the ground
--   Hold.drag(hold, fingerX, fingerZ, step)                       step: the grid, or nil for free
--   Hold.tap(hold)          Hold.step(hold, dt)                   turn on, turn off; call step every frame
--   local x, z, turn = Hold.along(hold.x, hold.z, deep, streets, 4)     or nil when no street is near
local Hold = {}
Hold.STICK = 0.65 -- of a cell: so far past the middle of a cell before it moves to the next
Hold.WHIRL = math.rad(55) -- a second
Hold.STEP = math.rad(30) -- it stops on a multiple of this

export type Hold = { x: number, z: number, turn: number, dx: number, dz: number, whirl: boolean, goal: number? }

function Hold.new(x: number, z: number, turn: number, fx: number, fz: number): Hold
	return { x = x, z = z, turn = turn, dx = x - fx, dz = z - fz, whirl = false, goal = nil }
end

local function snap(now: number, want: number, step: number): number
	if math.abs(want - now) <= step * Hold.STICK then
		return now
	end
	return now + math.floor((want - now) / step + 0.5) * step
end

function Hold.drag(h: Hold, fx: number, fz: number, step: number?)
	local x, z = fx + h.dx, fz + h.dz
	if step then
		h.x, h.z = snap(h.x, x, step), snap(h.z, z, step)
	else
		h.x, h.z = x, z
	end
end

function Hold.tap(h: Hold)
	if h.whirl then
		h.whirl, h.goal = false, math.ceil(h.turn / Hold.STEP - 1e-6) * Hold.STEP
	else
		h.whirl, h.goal = true, nil
	end
end

function Hold.step(h: Hold, dt: number)
	if h.whirl then
		h.turn += Hold.WHIRL * dt
	elseif h.goal then
		h.turn = math.min(h.goal, h.turn + Hold.WHIRL * 2 * dt)
		if h.turn >= h.goal then
			h.turn, h.goal = h.goal % (2 * math.pi), nil
		end
	end
end

-- A street: { ax, az, bx, bz, half } (half its width). The front of a piece is -Z, as everywhere on Roblox.
-- Where a piece of `deep` studs would stand beside the nearest street within `near` studs of its place: flush with the edge, facing it.
function Hold.along(x: number, z: number, deep: number, streets: { { number } }, near: number): (number?, number?, number?)
	local bx, bz, turn, least = nil :: number?, nil :: number?, nil :: number?, near
	for _, s in streets do
		local ux, uz = s[3] - s[1], s[4] - s[2]
		local long = math.sqrt(ux * ux + uz * uz)
		if long > 0 then
			ux, uz = ux / long, uz / long
			local far = math.clamp((x - s[1]) * ux + (z - s[2]) * uz, 0, long)
			local side = (z - s[2]) * ux - (x - s[1]) * uz -- left or right of it
			local sign = if side >= 0 then 1 else -1
			local out = s[5] + deep / 2
			local px, pz = s[1] + ux * far - uz * sign * out, s[2] + uz * far + ux * sign * out
			local d = math.sqrt((px - x) ^ 2 + (pz - z) ^ 2)
			if d <= least then
				-- -Z must point from the piece to the street
				bx, bz, turn, least = px, pz, math.atan2(-uz * sign, ux * sign), d
			end
		end
	end
	return bx, bz, turn
end

return Hold
