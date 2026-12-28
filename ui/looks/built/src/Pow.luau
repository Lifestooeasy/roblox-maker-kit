--!strict
-- Pow.luau: the parts of the comic look "Pow!": ink lines, hard shadows, plates that lean, bursts, speech bubbles.
-- Sizes are points for a phone of 667x375; put one UIScale on your ScreenGui for larger screens. No pictures needed.
--   Pow.plate(parent, o) -> frame, face     a flat plate with its shadow. o: size, position, hue, lean
--   Pow.button(parent, o) -> frame, set     a plate with a word, sinks onto its shadow. o: as plate, plus text, textSize, onTap.  set.text(s), set.off(true)
--   Pow.tile(parent, o) -> frame, set       56x56: a sign (emoji or picture id) over one word, set.badge(n)
--   Pow.tab(parent, o) -> frame, set        set.open(true): orange and 5 taller
--   Pow.bar(parent, o) -> frame, set        set.to(0..1)
--   Pow.star(parent, o) -> frame, words     a burst with 12 points, words tilted
--   Pow.bubble(parent, o) -> frame, words   speech: paper, ink line, a tail. o: text, tail (0 to 1 along the foot)
--   Pow.card(parent, o) -> frame, top       paper below, a coloured field above. o: hue, text
local Base = require(script.Parent:WaitForChild("Base"))
local make, frame, corner, line, words = Base.make, Base.frame, Base.corner, Base.line, Base.words
local hex = Color3.fromHex

local Pow = {}
Pow.INK, Pow.PAPER, Pow.SUN, Pow.GREY, Pow.RED = hex("1B0B33"), hex("FFF4DE"), hex("FFC62B"), hex("A79BBD"), hex("F23D3D")
-- one orange button on a screen; violet second; pale for Back and what is shut; deep for a price
Pow.HUE = { orange = hex("FF7A1F"), violet = hex("7A3FF2"), pale = hex("8D63E6"), deep = hex("4A1FA8"), sun = hex("FFC62B"), pink = hex("F0418F"), teal = hex("16B8A2") }
Pow.FONT = Enum.Font.Bangers
Pow.LINE, Pow.CORNER, Pow.LEAN, Pow.SHADOW = 2.5, 4, -2, Vector2.new(3, 4)

local function place(o: any): any
	return { Name = o.name or "Part", Size = o.size, Position = o.position or UDim2.new(), AnchorPoint = o.anchor or Vector2.zero, BackgroundTransparency = 1 }
end

function Pow.plate(parent: Instance, o: any): (any, any)
	local root = frame(parent, place(o))
	local lean = o.lean or Pow.LEAN
	local shadow = frame(root, { Name = "Shadow", BackgroundColor3 = Pow.INK, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(Pow.SHADOW.X, Pow.SHADOW.Y), Rotation = lean })
	corner(shadow, Pow.CORNER)
	local face = frame(root, { Name = "Face", BackgroundColor3 = o.hue or Pow.PAPER, Size = UDim2.fromScale(1, 1), Rotation = lean, ZIndex = 2 })
	corner(face, Pow.CORNER)
	line(face, Pow.INK, Pow.LINE)
	-- the shine: the upper left third, a hard edge
	local shine = frame(face, { Name = "Shine", Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	corner(shine, Pow.CORNER)
	make("UIGradient", {
		Rotation = 72,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.67), NumberSequenceKeypoint.new(0.34, 0.67), NumberSequenceKeypoint.new(0.345, 1), NumberSequenceKeypoint.new(1, 1) }),
	}, shine)
	return root, face
end

function Pow.button(parent: Instance, o: any): (any, any)
	local hue = o.hue or Pow.HUE.orange
	local root, face = Pow.plate(parent, { name = o.name or o.text, size = o.size or UDim2.fromOffset(126, 50), position = o.position, anchor = o.anchor, hue = hue, lean = o.lean })
	local label = words(root, string.upper(o.text), o.textSize or 30, Pow.FONT, Color3.new(1, 1, 1), Pow.INK, 3)
	local off = false
	Base.tap(root, function(down)
		local at = if down and not off then UDim2.fromOffset(Pow.SHADOW.X, Pow.SHADOW.Y) else UDim2.new()
		Base.move(face, 0.05, { Position = at })
		Base.move(label, 0.05, { Position = at })
	end, o.onTap) -- a button that is off still answers a tap: say there why it is off
	return root, {
		text = function(s: string)
			label.Text = string.upper(s)
		end,
		off = function(yes: boolean)
			off = yes
			face.BackgroundColor3 = if yes then Pow.GREY else hue
			face.Shine.Visible = not yes
		end,
	}
end

function Pow.tile(parent: Instance, o: any): (any, any)
	local root, face = Pow.plate(parent, { name = o.name or o.text, size = UDim2.fromOffset(56, 56), position = o.position, anchor = o.anchor, hue = o.hue or Pow.HUE.violet, lean = o.lean })
	if string.match(o.sign, "^rbxasset") then
		make("ImageLabel", { Name = "Sign", BackgroundTransparency = 1, Image = o.sign, Size = UDim2.fromOffset(38, 38), Position = UDim2.fromOffset(9, 2), ZIndex = 4 }, root)
	else
		local sign = words(root, o.sign, 28, Pow.FONT, Color3.new(1, 1, 1), Pow.INK, 0)
		sign.Name, sign.Size = "Sign", UDim2.new(1, 0, 0, 40)
	end
	local word = words(root, string.upper(o.text), 17, Pow.FONT, Color3.new(1, 1, 1), Pow.INK, 2.5)
	word.Size, word.Position = UDim2.new(1, 8, 0, 20), UDim2.new(0, -4, 1, -18)
	local dot = frame(root, { Name = "Badge", BackgroundColor3 = Pow.RED, Size = UDim2.fromOffset(23, 23), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(1, 0), ZIndex = 6, Visible = false })
	corner(dot, 12)
	line(dot, Pow.INK, 2)
	local count = words(dot, "", 14, Pow.FONT, Color3.new(1, 1, 1), Pow.INK, 0)
	Base.tap(root, function(down)
		Base.move(face, 0.05, { Position = if down then UDim2.fromOffset(Pow.SHADOW.X, Pow.SHADOW.Y) else UDim2.new() })
	end, o.onTap)
	return root, {
		badge = function(n: number)
			dot.Visible, count.Text = n > 0, tostring(n)
		end,
	}
end

function Pow.tab(parent: Instance, o: any): (any, any)
	local size = o.size or UDim2.fromOffset(84, 30)
	local root, face = Pow.plate(parent, { name = o.name or o.text, size = size, position = o.position, anchor = o.anchor, hue = Pow.HUE.pale, lean = o.lean })
	words(root, string.upper(o.text), 18, Pow.FONT, Color3.new(1, 1, 1), Pow.INK, 2.5)
	Base.tap(root, function() end, o.onTap)
	return root, {
		open = function(yes: boolean)
			face.BackgroundColor3 = if yes then Pow.HUE.orange else Pow.HUE.pale
			root.Size = if yes then size + UDim2.fromOffset(0, 5) else size
		end,
	}
end

function Pow.bar(parent: Instance, o: any): (any, any)
	local root, face = Pow.plate(parent, { name = o.name or "Bar", size = o.size or UDim2.fromOffset(200, 18), position = o.position, anchor = o.anchor, hue = Pow.PAPER, lean = o.lean or 0 })
	face.Shine.Visible = false
	local fill = frame(face, { Name = "Fill", BackgroundColor3 = o.hue or Pow.HUE.orange, Size = UDim2.fromScale(0, 1), ZIndex = 3 })
	corner(fill, Pow.CORNER)
	return root, {
		to = function(share: number)
			Base.move(fill, 0.18, { Size = UDim2.fromScale(math.clamp(share, 0, 1), 1) })
		end,
	}
end

function Pow.star(parent: Instance, o: any): (any, any)
	local side = o.side or 120
	local root = frame(parent, place({ name = o.name or "Star", size = UDim2.fromOffset(side, side), position = o.position, anchor = o.anchor }))
	-- three squares turned by 30 degrees make 12 points; the ink ones lie under the coloured ones, 5 points wider
	for layer, grow in { 5, 0 } do
		for turn = 0, 2 do
			local square = frame(root, {
				Name = "Point", BackgroundColor3 = if layer == 1 then Pow.INK else o.hue or Pow.SUN, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(side * 0.72 + grow * 2, side * 0.72 + grow * 2), Rotation = turn * 30, ZIndex = layer,
			})
			corner(square, 2)
		end
	end
	local label = words(root, string.upper(o.text), o.textSize or 34, Pow.FONT, Color3.new(1, 1, 1), Pow.INK, 4)
	label.Rotation = -7
	return root, label
end

function Pow.bubble(parent: Instance, o: any): (any, any)
	local root = frame(parent, place({ name = o.name or "Bubble", size = o.size or UDim2.fromOffset(180, 46), position = o.position, anchor = o.anchor }))
	local at = o.tail or 0.25
	-- the tail: a turned square under the paper, only its lower corner shows
	local tail = frame(root, { Name = "Tail", BackgroundColor3 = Pow.PAPER, Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(at, 0, 1, -2), Rotation = 45 })
	line(tail, Pow.INK, Pow.LINE)
	local paper = frame(root, { Name = "Paper", BackgroundColor3 = Pow.PAPER, Size = UDim2.fromScale(1, 1), ZIndex = 2 })
	corner(paper, 19)
	line(paper, Pow.INK, Pow.LINE)
	frame(root, { Name = "Join", BackgroundColor3 = Pow.PAPER, Size = UDim2.fromOffset(20, 8), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(at, 0, 1, -1), ZIndex = 3 })
	return root, words(root, string.upper(o.text), o.textSize or 17, Pow.FONT, Pow.INK, Pow.INK, 0)
end

function Pow.card(parent: Instance, o: any): (any, any)
	local root, face = Pow.plate(parent, { name = o.name or "Card", size = o.size or UDim2.fromOffset(120, 160), position = o.position, anchor = o.anchor, hue = Pow.PAPER, lean = o.lean or 0 })
	face.Shine.Visible = false
	local top = frame(face, { Name = "Top", BackgroundColor3 = o.hue or Pow.SUN, Size = UDim2.new(1, 0, 0.64, 0), ZIndex = 3 })
	corner(top, Pow.CORNER)
	local name = words(root, string.upper(o.text), 20, Pow.FONT, Pow.INK, Pow.INK, 0)
	name.Size, name.Position = UDim2.new(1, 0, 0.36, 0), UDim2.fromScale(0, 0.64)
	return root, top
end

return Pow
