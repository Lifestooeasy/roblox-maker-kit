--!strict
-- Layers.luau: the three layers of the tour on the screen, and what of it is taken by others: the game's own things, Roblox's jump button, the left thumb.
--   local layers = Layers.new(gui, look, host)      gui: PlayerGui; look.order: his layer; the glow one below, the card two below
--     layers.guide, layers.glow, layers.card     a Frame each over the whole screen (under Roblox's own bar); every tap goes through them
--     layers:taken() -> { box }     never on these: host.taken() (Rects or GuiObjects) and the jump button       layers:soft() -> { box }     rather not here: the room of the left thumb       layers:signs() -> { box }     nor on these: words in the world
--     layers:box(thing) -> box?     a GuiObject or Rect in pixels of these layers       layers:point(world) -> x, y, seen     a place in the world       layers:middle() -> x, y       layers:player() -> box? of the one who plays (host.player(), else host.root()), and is it the first of them?       layers:lies(thing, box) -> boolean     layers:destroy()
local Look = require("./Look")
local make = Look.make
local Layers = {}
Layers.__index = Layers

function Layers.new(gui: Instance, look: any, host: any): any
	local self = setmetatable({ gui = gui, host = host, screens = {} }, Layers) :: any
	for i, name in { "card", "glow", "guide" } do
		local screen = make("ScreenGui", { Name = "Tour" .. name, DisplayOrder = look.order - 3 + i, ResetOnSpawn = false, ClipToDeviceSafeArea = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Parent = gui })
		self[name] = make("Frame", { Name = "View", Size = UDim2.fromScale(1, 1), Active = false, Parent = screen })
		table.insert(self.screens, screen)
	end
	return self
end
function Layers.box(self: any, thing: any): { number }?
	return if thing == nil then nil else Look.box(thing, self.guide.AbsolutePosition)
end
function Layers.lies(self: any, thing: GuiObject, box: { number }): boolean -- does any of it lie in there (whether it is shown or not)
	local a, b = thing.AbsolutePosition - self.guide.AbsolutePosition, thing.AbsoluteSize
	return a.X < box[3] and a.X + b.X > box[1] and a.Y < box[4] and a.Y + b.Y > box[2]
end
local function touch(self: any, name: string): any -- a control of Roblox's own for the thumbs, when there is one
	local gui = self.gui:FindFirstChild("TouchGui")
	return gui and gui:FindFirstChild(name, true)
end
function Layers.taken(self: any): { { number } }
	local out = {}
	for _, thing in self.host.taken() do
		table.insert(out, self:box(thing))
	end
	table.insert(out, self:box(touch(self, "JumpButton")))
	table.insert(out, self:box(touch(self, "ThumbstickStart"))) -- the round thing itself; all the room round it is only `soft`
	return out
end
function Layers.soft(self: any): { { number } }
	local room = touch(self, "DynamicThumbstickFrame") or touch(self, "ThumbstickFrame")
	return { room and self:box(room) }
end
function Layers.thumb(self: any): { { number } } -- where a finger walks or jumps
	local out = Layers.soft(self)
	local jump = touch(self, "JumpButton")
	table.insert(out, jump and self:box(jump))
	return out
end
function Layers.signs(self: any): { { number } } -- words that hang in the world (host.signs), as they are seen now
	local out, up = {}, (workspace.CurrentCamera :: Camera).CFrame.UpVector
	for _, sign in self.host.signs() do
		local post = sign.Adornee or sign.Parent
		if post and post:IsA("BasePart") then -- which ones count says the host
			local mid = post.Position + sign.StudsOffsetWorldSpace
			local x, y, seen = self:point(mid)
			local _, above = self:point(mid + up)
			local stud, size = math.abs(y - above), sign.Size
			local w, h = (size.X.Scale * stud + size.X.Offset) / 2, (size.Y.Scale * stud + size.Y.Offset) / 2
			if seen then
				table.insert(out, { x - w, y - h, x + w, y + h })
			end
		end
	end
	return out
end
function Layers.point(self: any, world: Vector3): (number, number, boolean)
	local at, seen = workspace.CurrentCamera:WorldToScreenPoint(world)
	local zero = self.guide.AbsolutePosition
	return at.X - zero.X, at.Y - zero.Y, seen
end
function Layers.player(self: any): ({ number }?, boolean?) -- the one who plays, as they are seen now
	local shown = self.host.player()
	if shown then
		return self:box(shown), true
	end
	local root = self.host.root()
	if not root then
		return nil
	end
	local x, top, seen = self:point(root.Position + Vector3.new(0, 3, 0))
	local _, foot = self:point(root.Position - Vector3.new(0, 3, 0))
	local half = math.max(12, (foot - top) * 0.3)
	return if seen then { x - half, top, x + half, foot } else nil
end
function Layers.middle(self: any): (number, number)
	local size = self.guide.AbsoluteSize
	return size.X / 2, size.Y * 0.36
end
function Layers.destroy(self: any)
	for _, screen in self.screens do
		screen:Destroy()
	end
end
return Layers
