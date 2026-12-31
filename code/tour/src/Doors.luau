--!strict
-- Doors.luau: which buttons are there already. A button whose name stands in a step's `opens` is not on the screen before that step; when it comes it pops in once, with a shine, so that one sees it came.
--   local doors = Doors.new(look, { play, calm = () -> boolean, isOpen = (name) -> boolean })      isOpen: Tour's
--     doors:add(name, button)      a GuiObject of the game. The kit only sets its Visible: if the game hides it for reasons of its own, let it lie in a frame and hand that in; hand it in again when the screen is built anew
--     doors:step(dt)       four times a second it asks; what was open when the button was added is simply there
local Look = require("./Look")
local make = Look.make
local LONG = 0.45
local Doors = {}
Doors.__index = Doors

function Doors.new(look: any, o: any): any
	return setmetatable({ look = look, o = o, list = {} :: { [string]: any }, checks = 0 }, Doors)
end
function Doors.add(self: any, name: string, button: GuiObject)
	local was = self.list[name]
	local open = self.o.isOpen(name)
	self.list[name] = { button = button, open = open and (was == nil or was.open) }
	button.Visible = self.list[name].open
end
local function pops(self: any, door: any)
	door.button.Visible = true
	self.o.play("door")
	if self.o.calm() then
		return
	end
	local own = door.button:FindFirstChildOfClass("UIScale")
	door.scale, door.own, door.full, door.t = own or make("UIScale", { Name = "TourPop", Parent = door.button }), own ~= nil, if own then own.Scale else 1, 0
	local corner = door.button:FindFirstChildOfClass("UICorner")
	door.shine = make("UIGradient", { Rotation = 20, Offset = Vector2.new(-1, 0), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, 1), NumberSequenceKeypoint.new(0.5, 0.15), NumberSequenceKeypoint.new(0.65, 1), NumberSequenceKeypoint.new(1, 1) }) })
	door.streak = make("Frame", { Name = "TourShine", Size = UDim2.fromScale(1, 1), BackgroundColor3 = self.look.shine, ZIndex = 100, Parent = door.button }, door.shine, if corner then corner:Clone() else Look.round(0, 4))
end
function Doors.step(self: any, dt: number)
	self.checks -= dt
	local ask = self.checks <= 0
	self.checks = if ask then 0.25 else self.checks
	for name, door in self.list do
		if ask and door.button.Parent then
			local open = self.o.isOpen(name)
			if open and not door.open then
				pops(self, door)
			elseif not open and door.open then
				door.button.Visible = false
			end
			door.open = open
		end
		if door.t then
			door.t += dt
			local t = door.t
			door.scale.Scale = door.full * math.max(0.01, math.min(1, t / 0.13) * (1 + 0.32 * math.exp(-8 * t) * math.cos(t * 24)))
			door.shine.Offset = Vector2.new(-0.9 + 1.8 * math.clamp((t - 0.15) / LONG, 0, 1), 0)
			if t > LONG + 0.3 then
				door.streak:Destroy()
				if door.own then
					door.scale.Scale = door.full
				else
					door.scale:Destroy()
				end
				door.t, door.streak, door.scale, door.shine = nil, nil, nil, nil
			end
		end
	end
end
return Doors
