--!strict
-- Neon.luau: the parts of the look "Neon Night": a dark board, a bright tube a little inside its edge, a light heart in the tube.
-- Sizes are points for a phone; no pictures needed.
--   Neon.frame(parent, o) -> frame, set     the glowing frame everything is made from. o: size, position, tube, board, round, halo.  set.tube(name), set.chosen(true)
--   Neon.button(parent, o) -> frame, set    o: text, tube, board ("go", "stop", "gem" are lit), onTap.  set.text(s), set.off(true)
--   Neon.tab(parent, o) -> frame, set       set.open(true): lit
--   Neon.bar(parent, o) -> frame, set       set.to(0..1)
local Base = require(script.Parent:WaitForChild("Base"))
local make, frame, corner, line, words = Base.make, Base.frame, Base.corner, Base.line, Base.words
local hex, WHITE = Color3.fromHex, Color3.new(1, 1, 1)

local Neon = {}
Neon.INK = hex("0E0828")
Neon.FONT = Enum.Font.FredokaOne
-- tube = { the tube, its light heart }
local function pair(a: string, b: string): { Color3 }
	return { hex(a), hex(b) }
end
Neon.TUBE = {
	green = pair("46FF86", "D6FFE4"), violet = pair("C08BFF", "F0E2FF"), red = pair("FF6B78", "FFE0E3"), blue = pair("5CB2FF", "DCEEFF"), teal = pair("38F2E2", "D8FFFB"),
	orange = pair("FF9D2E", "FFEACB"), yellow = pair("FFE83D", "FFFBD0"), pink = pair("FF74BD", "FFE0F1"), gold = pair("FFC93D", "FFF1C4"), ice = pair("C9DCFF", "FFFFFF"),
}
-- board = { top, bottom }
Neon.BOARD = {
	plate = pair("26197A", "100838"), window = pair("22166F", "100838"), card = pair("33259A", "1F1568"),
	go = pair("21BD5C", "08762F"), stop = pair("FF4A5C", "C40F2C"), gem = pair("9A4DFF", "5A1FC0"), off = pair("134035", "0C2A2A"),
}
local RIM, TUBE, HEART = 2, 3, 1 -- points: the dark edge, the tube, its heart

function Neon.frame(parent: Instance, o: any): (any, any)
	local round = o.round or 14
	local tube = Neon.TUBE[o.tube or "ice"]
	local root = frame(parent, { Name = o.name or "Neon", Size = o.size, Position = o.position or UDim2.new(), AnchorPoint = o.anchor or Vector2.zero })
	corner(root, round)
	local board = Neon.BOARD[o.board or "plate"]
	local fill = make("UIGradient", { Rotation = 90, Color = ColorSequence.new(board[1], board[2]) }, root)
	-- light round it: two wide, faint lines. For windows and the one main thing, not for every small part
	if o.halo then
		for _, ring in { { 6, 0.75 }, { 12, 0.9 } } do
			local halo = frame(root, { Name = "Halo", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0 })
			corner(halo, round)
			line(halo, tube[1], ring[1], ring[2])
		end
	end
	local function ringAt(name: string, inset: number, colour: Color3, thick: number): any
		local ring = frame(root, { Name = name, BackgroundTransparency = 1, Position = UDim2.fromOffset(inset, inset), Size = UDim2.new(1, -2 * inset, 1, -2 * inset) })
		corner(ring, math.max(0, round - inset))
		return line(ring, colour, thick)
	end
	local edge = ringAt("Edge", RIM + TUBE, tube[1], TUBE)
	local heart = ringAt("Heart", RIM + TUBE - 1, tube[2], HEART)
	local now = tube
	return root, {
		tube = function(name: string)
			now = Neon.TUBE[name]
			edge.Color, heart.Color = now[1], now[2]
		end,
		board = function(name: string)
			fill.Color = ColorSequence.new(Neon.BOARD[name][1], Neon.BOARD[name][2])
		end,
		chosen = function(yes: boolean)
			edge.Color = if yes then WHITE else now[1]
		end,
	}
end

function Neon.button(parent: Instance, o: any): (any, any)
	local board = o.board or "plate"
	local root, paint = Neon.frame(parent, { name = o.name or o.text, size = o.size or UDim2.fromOffset(140, 48), position = o.position, anchor = o.anchor, tube = o.tube, board = board, halo = o.halo })
	local label = words(root, o.text, o.textSize or 18, Neon.FONT, WHITE, Neon.INK, 2)
	local scale = make("UIScale", {}, root)
	Base.tap(root, function(down)
		Base.move(scale, 0.08, { Scale = if down then 0.96 else 1 })
	end, o.onTap)
	return root, {
		text = function(s: string)
			label.Text = s
		end,
		off = function(yes: boolean)
			paint.board(if yes then "off" else board)
			label.TextTransparency = if yes then 0.35 else 0
		end,
	}
end

function Neon.tab(parent: Instance, o: any): (any, any)
	local root, paint = Neon.frame(parent, { name = o.name or o.text, size = o.size or UDim2.fromOffset(90, 36), position = o.position, anchor = o.anchor, tube = o.tube, round = 10 })
	words(root, o.text, 15, Neon.FONT, WHITE, Neon.INK, 2)
	Base.tap(root, function() end, o.onTap)
	return root, {
		open = function(yes: boolean)
			paint.board(if yes then "card" else "plate")
			paint.chosen(yes)
		end,
	}
end

function Neon.bar(parent: Instance, o: any): (any, any)
	local root = frame(parent, { Name = o.name or "Bar", Size = o.size or UDim2.fromOffset(200, 12), Position = o.position or UDim2.new(), AnchorPoint = o.anchor or Vector2.zero, BackgroundColor3 = Neon.INK })
	corner(root, 6)
	local tube = Neon.TUBE[o.tube or "teal"]
	local fill = frame(root, { Name = "Fill", BackgroundColor3 = tube[1], Size = UDim2.fromScale(0, 1) })
	corner(fill, 6)
	line(fill, tube[2], 1)
	return root, {
		to = function(share: number)
			Base.move(fill, 0.18, { Size = UDim2.fromScale(math.clamp(share, 0, 1), 1) })
		end,
	}
end

return Neon
