--!strict
-- Bubble.luau: ONE bubble for the whole crowd: name, mood, wants and the last thought of the person that was tapped. It hangs on their part, so it goes along by itself.
--   local bubble = Bubble.new(playerGui, { food = "🍩", fun = "🎢", rest = "🪑" })
--   bubble:show(person)              after a tap; bubble:show(nil) shuts it
--   bubble:frame(walkers)            every frame
local Crowd = require("./Crowd")
local Walkers = require("./Walkers")

local Bubble = {}
Bubble.__index = Bubble
Bubble.FACE = { happy = "\u{1F604}", calm = "\u{1F610}", cross = "\u{1F620}" } :: { [string]: string }
export type Bubble = typeof(setmetatable({} :: {
	gui: BillboardGui, title: TextLabel, wants: TextLabel, thought: TextLabel, icons: { [string]: string }, person: Crowd.Person?, written: string,
}, Bubble))

local function line(parent: Instance, order: number, high: number, size: number, bold: boolean): TextLabel
	local label = Instance.new("TextLabel")
	label.LayoutOrder, label.Size, label.BackgroundTransparency = order, UDim2.new(1, 0, 0, high), 1
	label.TextSize, label.TextColor3, label.TextWrapped = size, Color3.fromRGB(40, 40, 60), true
	label.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
	label.Parent = parent
	return label
end
function Bubble.new(parent: Instance, icons: { [string]: string }?): Bubble
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Size, gui.StudsOffset, gui.AlwaysOnTop = "CrowdBubble", UDim2.fromOffset(220, 88), Vector3.new(0, 3.5, 0), true
	gui.Active, gui.Enabled, gui.ResetOnSpawn = false, false, false
	local frame = Instance.new("Frame")
	frame.Size, frame.BackgroundColor3, frame.Active, frame.Parent = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), false, gui
	local corner, list = Instance.new("UICorner"), Instance.new("UIListLayout")
	corner.CornerRadius, corner.Parent = UDim.new(0, 12), frame
	list.SortOrder, list.VerticalAlignment, list.Parent = Enum.SortOrder.LayoutOrder, Enum.VerticalAlignment.Center, frame
	local title, wants, thought = line(frame, 1, 22, 16, true), line(frame, 2, 20, 14, false), line(frame, 3, 36, 14, false)
	gui.Parent = parent
	return setmetatable({ gui = gui, title = title, wants = wants, thought = thought, icons = icons or {}, person = nil, written = "" }, Bubble) :: any
end
-- "food" at 0.7 becomes ●●●○
function Bubble.bar(much: number): string
	local full = math.clamp(math.round(much * 4), 0, 4)
	return string.rep("\u{25CF}", full) .. string.rep("\u{25CB}", 4 - full)
end
function Bubble.text(p: Crowd.Person, icons: { [string]: string }): (string, string, string)
	local names, wants = {}, {}
	for want in p.wants do
		table.insert(names, want)
	end
	table.sort(names)
	for _, want in names do
		table.insert(wants, `{icons[want] or want} {Bubble.bar(p.wants[want])}`)
	end
	return `{Bubble.FACE[Crowd.face(p)]} {p.name}`, table.concat(wants, "  "), `"{p.thought}"`
end
function Bubble.show(self: Bubble, p: Crowd.Person?)
	self.person, self.written = p, ""
	if not p then
		self.gui.Enabled = false
	end
end
function Bubble.frame(self: Bubble, walkers: Walkers.Walkers)
	local p = self.person
	if not p then
		return
	end
	local part = walkers:part(p) -- nil while they are inside a building
	if self.gui.Adornee ~= part then
		self.gui.Adornee = part :: any
	end
	self.gui.Enabled = part ~= nil
	local title, wants, thought = Bubble.text(p, self.icons)
	local all = title .. wants .. thought
	if all ~= self.written then -- a text is only written when it is another one
		self.written = all
		self.title.Text, self.wants.Text, self.thought.Text = title, wants, thought
	end
end

return Bubble
