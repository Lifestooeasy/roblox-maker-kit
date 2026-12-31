--!strict
-- Look.luau: how all of it looks: colours, letters, edges. A game hands in only what is different:
--   local look = Look.with({ accent = Color3.fromHex("E2570A"), font = Font.fromEnum(Enum.Font.GothamBlack) })
--   Look.make(class, props, kid, ...) -> Instance     Look.rich(say, look) -> rich text, the {word} in the accent colour     Look.ruler(parent, look) -> (text, size) -> width in pixels
--   Look.picture(got) -> GuiObject?     what host.picture(name) gave: "rbxassetid://...", or { image, x, y, w, h } (a piece of a sheet), or a GuiObject of the game's own (a drawn icon; it is cloned)
--   Look.whole(thing) -> Rect?     a bar or window with every button that hangs on it, also outside of its frame: for host.taken()
--   Look.box(thing, zero) -> { l, t, r, b }?     a Rect, or a GuiObject that can be seen, in pixels from `zero`; nil: it is not there
local Look = {}
local Wording = require("./Wording")
local hex = Color3.fromHex
Look.DEFAULT = {
	ink = hex("171B4E"), paper = hex("FBFBFF"), -- the bubble: its letters and edge, its ground
	accent = hex("D9480F"), -- the word that counts, on paper
	glow = hex("FFD23F"), shine = hex("FFFFFF"), good = hex("2FB65D"), print = hex("FFE28A"), -- the ring round what is meant, the streak of light, done, the marks on the ground
	burst = "paper", prints = "paw", -- what flies when something is done: "paper", or "drops" (round, long in flight); what lies on the ground: "paw", "wet" (round spots), or a print of the game's own: { { middle x, y, width, height }, ... }, rounds as shares of its size (Trail)
	step = { size = 1.5, stride = 2.4, side = 0.75, most = 8 }, -- the prints: studs large, from one to the next, from the middle of the way; how many at once
	confetti = { hex("FF5D5D"), hex("FFC93C"), hex("4CC9F0"), hex("5BD66F"), hex("C77DFF") },
	font = Font.fromEnum(Enum.Font.FredokaOne), size = 18, big = 24, small = 15, lead = 0.042, biggest = 42, outline = 3, round = 16, -- letters on a phone and on a computer, and of the tag; pixels
	face = nil :: Font?, -- what is read is drawn in it, else in `font`; how large everything is comes from `font` all the same
	order = 60, -- DisplayOrder of his layer; the glow lies one below, the card of the goal two below
	large = 0.28, speaks = 0.28, waits = 0.2, most = 210, -- how high he is, shares of the screen: for a great moment (as while he speaks: a large one is in the way), while he speaks, while he waits; most: never more pixels while he speaks (the others in proportion)
	desk = 3, tallest = 0.62, -- on a computer (600 pixels high and more) so many times as large as that, and never more than this share of the screen while he speaks; his letters there: `lead` of its height, `biggest` at the most
	near = 0.27, -- and in the world, however near the camera comes: never more of the screen
	name = true, -- a small plate with his name at the bubble
	goalAt = UDim2.new(0.5, 0, 0, 8), -- where the card lies (its upper middle); it goes down as far as it must to be free
	crowded = "near", -- a page full of words, no room for that card under its place: "near": it lies in the free place that is nearest; "hide": it stays away until there is room, what is meant glows
	spotlight = nil :: number?, -- 1, 2, 3: in a step with `core` the screen goes grey but for the button that is meant (Spotlight has the three looks); nil: only the ring
	firm = false, -- HE STAYS LARGE as long as a step is on: his whole line stays readable (it never shrinks to the tag), the grey of a `core` step stays until something is pressed (Beam), and he stands right at the button if there is room, no farther than `reach`
	reach = 0.1, -- (firm) from his side to the button at the most, share of the height of the screen; he goes farther only if there is no room
	corner = nil :: any, -- { side = "left" | "right", high = share of the screen }: when he speaks of a button he stands small down in that corner, never beside it (a step's at() with near = true: beside it all the same); nil: beside it
	home = nil :: UDim2?, -- where he stands when he speaks of nothing on the screen; nil: at the left
	letters = 50, -- a second
	read = nil :: ((string) -> string)?, -- the game's words in the player's language (Wording.read); nil: as they are written
}
export type Look = typeof(Look.DEFAULT)

function Look.with(mine: any?): Look
	local look: any = table.clone(Look.DEFAULT)
	for k, v in mine or {} :: any do
		look[k] = v
	end
	look.face = look.face or look.font
	return look
end
function Look.letters(look: any, tall: number): number -- how large he speaks on a screen that is so many pixels high
	return if tall >= 600 then math.floor(math.clamp(tall * look.lead, look.big, look.biggest)) else look.size
end
function Look.make(class: string, props: { [string]: any }, ...: Instance): any
	local o = Instance.new(class) :: any
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
		if props.BackgroundTransparency == nil and props.BackgroundColor3 == nil then
			o.BackgroundTransparency = 1
		end
	end
	for k, v in props do
		if k ~= "Parent" then
			o[k] = v
		end
	end
	for _, kid in { ... } do
		kid.Parent = o
	end
	o.Parent = props.Parent
	return o
end
-- What hears a tap on him, his words or the card: a button of its own over what is drawn, and nothing that is drawn is a button. While the game itself hears every finger (Host.through)
-- only this one goes: one cannot see it, so nothing changes to the eye.
function Look.touch(parent: Instance, order: number): any
	return Look.make("TextButton", { Name = "Touch", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), ZIndex = order, Selectable = false, Parent = parent })
end
function Look.round(share: number, pixels: number?): Instance
	return Look.make("UICorner", { CornerRadius = UDim.new(share, pixels or 0) })
end

local SAFE = { ["&"] = "&amp;", ["<"] = "&lt;", [">"] = "&gt;" }
function Look.rich(say: string, look: any): string
	local out = ""
	for _, p in Wording.parts(say) do
		local text = string.gsub(p.text, "[&<>]", SAFE)
		out ..= if p.accent then `<font color="#{look.accent:ToHex()}">{text}</font>` else text
	end
	return out
end
function Look.ruler(parent: Instance, look: any): (string, number) -> number
	local label = Look.make("TextLabel", { Name = "Ruler", FontFace = look.font, TextTransparency = 1, Size = UDim2.fromOffset(2000, 80), Position = UDim2.fromOffset(-4000, 0), Parent = parent })
	return function(text, size)
		label.TextSize, label.Text = size, text
		return label.TextBounds.X
	end
end
function Look.picture(got: any): any
	if typeof(got) == "Instance" then
		return got:Clone()
	elseif type(got) == "string" and got ~= "" then
		return Look.make("ImageLabel", { Image = got, ScaleType = Enum.ScaleType.Fit })
	elseif type(got) == "table" and got.image then
		return Look.make("ImageLabel", { Image = got.image, ImageRectOffset = Vector2.new(got.x, got.y), ImageRectSize = Vector2.new(got.w, got.h), ScaleType = Enum.ScaleType.Fit })
	end
	return nil
end
function Look.box(thing: any, zero: Vector2): { number }?
	if typeof(thing) == "Rect" then
		return { thing.Min.X - zero.X, thing.Min.Y - zero.Y, thing.Max.X - zero.X, thing.Max.Y - zero.Y }
	elseif typeof(thing) ~= "Instance" or not thing:IsA("GuiObject") or not Look.seen(thing) then
		return nil
	end
	local a, b = (thing :: any).AbsolutePosition - zero, (thing :: any).AbsoluteSize
	return { a.X, a.Y, a.X + b.X, a.Y + b.Y }
end
function Look.whole(thing: any): Rect? -- a bar or window with all the buttons that hang on it: rows of tabs often stand out of their frame. For host.taken()
	if not thing or not Look.seen(thing) then
		return nil
	end
	local p, q = thing.AbsolutePosition, thing.AbsoluteSize
	local l, t, r, b = p.X, p.Y, p.X + q.X, p.Y + q.Y
	local function look(o: any)
		for _, c in o:GetChildren() do
			if c:IsA("GuiObject") and c.Visible then
				if c:IsA("GuiButton") or c:IsA("ScrollingFrame") then
					local at, size = c.AbsolutePosition, c.AbsoluteSize
					l, t, r, b = math.min(l, at.X), math.min(t, at.Y), math.max(r, at.X + size.X), math.max(b, at.Y + size.Y)
				end
				if not c:IsA("ScrollingFrame") and not c:IsA("ViewportFrame") then -- what a list hides does not count
					look(c)
				end
			end
		end
	end
	look(thing)
	return Rect.new(l, t, r, b)
end
function Look.seen(thing: any): boolean -- on the screen, with all that it lies in
	local o = thing
	while o and o:IsA("GuiObject") do
		if not o.Visible then
			return false
		end
		o = o.Parent
	end
	return o ~= nil and (not o:IsA("LayerCollector") or o.Enabled) and thing.AbsoluteSize.X > 1
end
return Look
