--!strict
-- Beam.luau: WHEN the screen goes grey but for the button that is meant, and where the arrow stands. Pure, no Roblox; Spotlight draws it.
--   local beam = Beam.new(firm?)     firm (look.firm): it stays until something is pressed; else it goes by itself after LASTS seconds
--     beam:mean(key?, step?)     the button that is meant now (step and name) and the step it belongs to, or nil     beam:due() -> is it there, or about to come
--           beam:step(dt, may) -> on     may: false while a race runs or something is bought: it goes at once and comes back
--     beam:beside()       they pressed SOMETHING ELSE: it goes, and does not come back for that step           beam:pressed()     the button itself: done      beam:anew()     another button of the same name is meant now
--     beam:over(step)     that step was put aside: when it comes again, there is no grey
-- IT SUGGESTS, IT NEVER FORCES: the grey takes no tap, and each button has it once in a visit.
local Beam = { WAIT = 0.45, LASTS = 8 } -- seconds until it comes (a page slides in), until it goes by itself
Beam.__index = Beam
type Box = { number }

function Beam.new(firm: boolean?): any
	return setmetatable({ had = {} :: { [string]: boolean }, free = {} :: { [string]: boolean }, key = nil :: string?, of = nil :: string?, on = false, t = 0, waits = 0, firm = firm == true, may = false }, Beam)
end
local function ends(self: any)
	self.on, self.t, self.waits = false, 0, 0
end
local function wanted(self: any): boolean
	return self.key ~= nil and not self.had[self.key] and not (self.of and self.free[self.of])
end
function Beam.mean(self: any, key: string?, step: string?)
	if key ~= self.key then
		ends(self)
	end
	self.key, self.of = key, step
end
function Beam.step(self: any, dt: number, may: boolean): boolean
	self.may = may
	if not may or not wanted(self) then
		ends(self)
	elseif self.on then
		self.t += dt
		if self.t >= Beam.LASTS and not self.firm then
			self:pressed()
		end
	else
		self.waits += dt
		self.on = self.waits >= Beam.WAIT
	end
	return self.on
end
function Beam.pressed(self: any)
	if self.key then
		self.had[self.key] = true
	end
	ends(self)
end
function Beam.anew(self: any)
	if self.key then
		self.had[self.key] = nil
	end
end
function Beam.over(self: any, step: string)
	self.free[step] = true
end
function Beam.beside(self: any)
	if self.of then
		self.free[self.of] = true
	end
	self:pressed()
end
function Beam.due(self: any): boolean
	return self.may and wanted(self)
end

local function meets(a: Box, b: Box): boolean
	return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4]
end
local SLACK = 16 -- pixels: the arrow is slimmer than its box, and beside the safe part of a phone there is still screen
function Beam.side(box: Box, w: number, h: number, long: number, off: { Box }?): string
	local x, y, half = (box[1] + box[3]) / 2, (box[2] + box[4]) / 2, long * 0.4
	local names, boxes = { "top", "bottom", "left", "right" }, { { x - half, box[2] - long, x + half, box[2] }, { x - half, box[4], x + half, box[4] + long }, { box[1] - long, y - half, box[1], y + half }, { box[3], y - half, box[3] + long, y + half } }
	local second: string? = nil
	for i, b in boxes do
		if b[1] >= -SLACK and b[2] >= 0 and b[3] <= w + SLACK and b[4] <= h then
			local free = true
			for _, o in off or {} :: { Box } do
				free = free and not meets(b, o)
			end
			if free then
				return names[i]
			end
			second = second or names[i]
		end
	end
	return second or (if y > h / 2 then "top" else "bottom")
end
return Beam
