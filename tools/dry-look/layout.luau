-- layout.luau: where everything on a screen lies, without Studio. Reads the ScreenGuis of a stand-in world and returns a flat list of boxes
-- in the order they are drawn. Used by the pictures (look.luau) and by ../screen-faults.
--   local items, objects = layout(guis, { w = 844, h = 390, safe = { left = 47, top = 0, right = 47, bottom = 21 } })      objects[i] is what items[i] was made from
-- It knows: UDim2, AnchorPoint, UIScale, UIPadding, UIListLayout, UIGridLayout, AutomaticSize, UISizeConstraint, UIAspectRatioConstraint,
-- UITextSizeConstraint, ClipsDescendants, ZIndex. It does NOT know: Rotation, UIFlexItem, list wrapping, rich text. Letter widths are estimates.
local Letters = require("../../code/ui-kit/src/Letters")

local rbx = require("@lune/roblox")
local Enum = rbx.Enum
local function get(o: any, key: string, other: any?): any
	local ok, value = pcall(function()
		return o[key]
	end)
	if ok and value ~= nil then
		return value
	end
	return other
end
local function name(e: any): string
	return if e then e.Name else ""
end
local function child(o: any, class: string): any
	return o:FindFirstChildOfClass(class)
end
local function isGui(o: any): boolean
	return o:IsA("GuiObject")
end
local function shown(o: any): { any }
	local list = {}
	for i, c in o:GetChildren() do
		if isGui(c) and get(c, "Visible") then
			table.insert(list, { c = c, i = i })
		end
	end
	return list
end
local function isText(o: any): boolean
	return o:IsA("TextLabel") or o:IsA("TextButton") or o:IsA("TextBox")
end
local function plain(text: string): string -- rich text marks are not letters
	return (string.gsub(text, "<[^>]*>", ""))
end

-- The lines of a text at a size, broken at spaces when it wraps.
local function lines(text: string, size: number, room: number, wraps: boolean): ({ string }, number)
	local out, widest = {}, 0
	for _, line in string.split(plain(text), "\n") do
		local now = ""
		for _, word in string.split(line, " ") do
			local try = if now == "" then word else now .. " " .. word
			if wraps and now ~= "" and Letters.wide(try) * size > room then
				table.insert(out, now)
				now = word
			else
				now = try
			end
		end
		table.insert(out, now)
	end
	for _, line in out do
		widest = math.max(widest, Letters.wide(line) * size)
	end
	return out, widest
end

local function padding(o: any, w: number, h: number, s: number): (number, number, number, number)
	local p = child(o, "UIPadding")
	if not p then
		return 0, 0, 0, 0
	end
	local function side(key, of)
		local u = p[key]
		return u.Scale * of + u.Offset * s
	end
	return side("PaddingLeft", w), side("PaddingTop", h), side("PaddingRight", w), side("PaddingBottom", h)
end

local function ordered(o: any, lay: any): { any }
	local list = shown(o)
	local byName = lay.SortOrder == Enum.SortOrder.Name
	table.sort(list, function(a, b)
		local x, y
		if byName then
			x, y = a.c.Name, b.c.Name
		else
			x, y = a.c.LayoutOrder, b.c.LayoutOrder
		end
		if x == y then
			return a.i < b.i
		end
		return x < y
	end)
	return list
end

local function aligned(alignment: any, room: number, used: number): number
	local n = alignment.Name
	return if n == "Center" then (room - used) / 2 elseif n == "Right" or n == "Bottom" then room - used else 0
end

local measure -- (o, parent width, parent height, scale of the offsets) -> width, height, own factor

-- Places the children of a box whose inner rect is x, y, w, h. Returns { {object, x, y, w, h, factor} } and the size they take.
local function place(o: any, x: number, y: number, w: number, h: number, s: number): ({ any }, number, number)
	local out, usedW, usedH = {}, 0, 0
	local list, grid = child(o, "UIListLayout"), child(o, "UIGridLayout")
	if list then
		local flat = list.FillDirection == Enum.FillDirection.Horizontal
		local gap = list.Padding.Scale * (if flat then w else h) + list.Padding.Offset * s
		local sizes, along, across = {}, 0, 0
		for n, one in ordered(o, list) do
			local cw, ch, k = measure(one.c, w, h, s)
			table.insert(sizes, { one.c, cw, ch, k })
			along += (if flat then cw else ch) + (if n > 1 then gap else 0)
			across = math.max(across, if flat then ch else cw)
		end
		local at = if flat then x + aligned(list.HorizontalAlignment, w, along) else y + aligned(list.VerticalAlignment, h, along)
		for _, one in sizes do
			local c, cw, ch, k = table.unpack(one)
			if flat then
				table.insert(out, { c, at, y + aligned(list.VerticalAlignment, h, ch), cw, ch, k })
				at += cw + gap
			else
				table.insert(out, { c, x + aligned(list.HorizontalAlignment, w, cw), at, cw, ch, k })
				at += ch + gap
			end
		end
		usedW, usedH = if flat then along else across, if flat then across else along
	elseif grid then
		local cell, gap = grid.CellSize, grid.CellPadding
		local cw, ch = cell.X.Scale * w + cell.X.Offset * s, cell.Y.Scale * h + cell.Y.Offset * s
		local gx, gy = gap.X.Scale * w + gap.X.Offset * s, gap.Y.Scale * h + gap.Y.Offset * s
		local all = ordered(o, grid)
		local across = math.max(1, math.floor((w + gx + 0.5) / math.max(1, cw + gx)))
		local most = grid.FillDirectionMaxCells
		if most > 0 then
			across = math.min(across, most)
		end
		across = math.min(across, math.max(1, #all))
		local rows = math.ceil(#all / across)
		usedW, usedH = across * cw + (across - 1) * gx, rows * ch + math.max(0, rows - 1) * gy
		local left, top = x + aligned(grid.HorizontalAlignment, w, usedW), y + aligned(grid.VerticalAlignment, h, usedH)
		for n, one in all do
			local col, row = (n - 1) % across, (n - 1) // across
			table.insert(out, { one.c, left + col * (cw + gx), top + row * (ch + gy), cw, ch, s })
		end
	else
		for _, one in shown(o) do
			local c = one.c
			local cw, ch, k = measure(c, w, h, s)
			local pos, anchor = c.Position, get(c, "AnchorPoint", nil) or { X = 0, Y = 0 }
			local cx = x + pos.X.Scale * w + pos.X.Offset * s - anchor.X * cw
			local cy = y + pos.Y.Scale * h + pos.Y.Offset * s - anchor.Y * ch
			table.insert(out, { c, cx, cy, cw, ch, k })
			usedW, usedH = math.max(usedW, cx + cw - x), math.max(usedH, cy + ch - y)
		end
	end
	return out, usedW, usedH
end

function measure(o: any, pw: number, ph: number, s: number): (number, number, number)
	local size = o.Size
	local own = child(o, "UIScale")
	local k = if own then own.Scale else 1
	local w = size.X.Scale * pw + size.X.Offset * s
	local h = size.Y.Scale * ph + size.Y.Offset * s
	local auto = get(o, "AutomaticSize")
	local autoX = auto == Enum.AutomaticSize.X or auto == Enum.AutomaticSize.XY
	local autoY = auto == Enum.AutomaticSize.Y or auto == Enum.AutomaticSize.XY
	if autoX or autoY then
		local l, t, r, b = padding(o, w, h, s)
		local _, usedW, usedH = place(o, 0, 0, math.max(0, w - l - r), math.max(0, h - t - b), s)
		if isText(o) and o.Text ~= "" then
			local textSize = o.TextSize * s
			local wraps = o.TextWrapped and not autoX
			local text, widest = lines(o.Text, textSize, w - l - r, wraps)
			usedW, usedH = math.max(usedW, widest), math.max(usedH, #text * textSize * o.LineHeight)
		end
		if autoX then
			w = math.max(w, usedW + l + r)
		end
		if autoY then
			h = math.max(h, usedH + t + b)
		end
	end
	local shape = child(o, "UIAspectRatioConstraint")
	if shape then
		if w / math.max(h, 1e-6) > shape.AspectRatio then
			w = h * shape.AspectRatio
		else
			h = w / shape.AspectRatio
		end
	end
	local limit = child(o, "UISizeConstraint")
	if limit then
		w = math.max(limit.MinSize.X * s, math.min(limit.MaxSize.X * s, w))
		h = math.max(limit.MinSize.Y * s, math.min(limit.MaxSize.Y * s, h))
	end
	return w * k, h * k, s * k
end

local function rgb(c: any): { number }
	return { math.floor(c.R * 255 + 0.5), math.floor(c.G * 255 + 0.5), math.floor(c.B * 255 + 0.5) }
end

local function gradientOf(o: any): any
	local g = child(o, "UIGradient")
	if not g or g.Enabled == false then
		return nil
	end
	local colours, fades = {}, {}
	for _, k in g.Color.Keypoints do
		table.insert(colours, { k.Time, rgb(k.Value) })
	end
	for _, k in g.Transparency.Keypoints do
		table.insert(fades, { k.Time, 1 - k.Value })
	end
	return { turn = g.Rotation, colours = colours, alphas = fades }
end

local function strokeOf(o: any, s: number): (any, any) -- the line round the letters, the line round the box
	local text, box
	for _, one in o:GetChildren() do
		if one.ClassName == "UIStroke" and one.Enabled ~= false then
			local stroke = { color = rgb(one.Color), width = one.Thickness * s, alpha = 1 - one.Transparency }
			if isText(o) and one.ApplyStrokeMode == Enum.ApplyStrokeMode.Contextual then
				text = stroke
			else
				box = stroke
			end
		end
	end
	return text, box
end

local function describe(o: any, x: number, y: number, w: number, h: number, s: number): any
	local corner = child(o, "UICorner")
	local radius = 0
	if corner then
		local r = corner.CornerRadius
		radius = math.min(r.Scale * math.min(w, h) + r.Offset * s, math.min(w, h) / 2)
	end
	local letters, line = strokeOf(o, s)
	local item: any = {
		class = o.ClassName, name = o.Name, x = x, y = y, w = w, h = h, radius = radius,
		button = o:IsA("GuiButton"), active = get(o, "Active", false),
		bg = { color = rgb(o.BackgroundColor3), alpha = 1 - o.BackgroundTransparency },
		gradient = gradientOf(o), stroke = line,
	}
	if o:IsA("ImageLabel") or o:IsA("ImageButton") then
		local alpha = 1 - o.ImageTransparency
		if o.Image ~= "" and alpha > 0 then
			item.image = { id = o.Image, alpha = alpha, color = rgb(o.ImageColor3), fit = o.ScaleType.Name }
		end
	elseif o:IsA("ViewportFrame") then
		item.viewport = true
	end
	if isText(o) and o.Text ~= "" and o.TextTransparency < 1 then
		local l, t, r, b = padding(o, w, h, s)
		local roomW, roomH = w - l - r, h - t - b
		local size = o.TextSize * s
		if o.TextScaled then
			local one = plain(o.Text)
			size = math.min(100 * s, roomH, roomW / math.max(0.01, Letters.wide(one)))
			local most = child(o, "UITextSizeConstraint")
			if most then
				size = math.max(most.MinTextSize * s, math.min(most.MaxTextSize * s, size))
			end
		end
		local text, widest = lines(o.Text, size, roomW, o.TextWrapped)
		local tall = #text * size * o.LineHeight
		local ax, ay = o.TextXAlignment.Name, o.TextYAlignment.Name
		local tx = x + l + (if ax == "Center" then (roomW - widest) / 2 elseif ax == "Right" then roomW - widest else 0)
		local ty = y + t + (if ay == "Center" then (roomH - tall) / 2 elseif ay == "Bottom" then roomH - tall else 0)
		local font = o.FontFace
		item.text = {
			lines = text, size = size, color = rgb(o.TextColor3), alpha = 1 - o.TextTransparency, x = ax, stroke = letters,
			line = size * o.LineHeight, weight = font.Weight.Value, family = string.match(font.Family, "([^/]+)%.json$") or "",
			-- where the letters really are, which can be outside the box
			box = { x = tx, y = ty, w = widest, h = tall },
		}
	end
	return item
end

local function walk(items: { any }, objects: { any }, o: any, x: number, y: number, w: number, h: number, s: number, clip: any, path: string, parent: number)
	local item = describe(o, x, y, w, h, s)
	item.path, item.clip, item.parent = path, clip, parent
	table.insert(items, item)
	local me = #items
	objects[me] = o
	local inside = clip
	if o.ClipsDescendants or o:IsA("ScrollingFrame") then
		local cx, cy = math.max(x, clip.x), math.max(y, clip.y)
		inside = { x = cx, y = cy, w = math.max(0, math.min(x + w, clip.x + clip.w) - cx), h = math.max(0, math.min(y + h, clip.y + clip.h) - cy), by = path }
		item.scrolls = o:IsA("ScrollingFrame") or nil
	end
	local l, t, r, b = padding(o, w, h, s)
	local kids = place(o, x + l, y + t, math.max(0, w - l - r), math.max(0, h - t - b), s)
	if o:IsA("ScrollingFrame") then
		local at = o.CanvasPosition
		for _, one in kids do
			one[2] -= at.X * s
			one[3] -= at.Y * s
		end
	end
	for n, one in kids do
		one.n = n
	end
	table.sort(kids, function(a, c)
		local za, zc = a[1].ZIndex, c[1].ZIndex
		return if za == zc then a.n < c.n else za < zc
	end)
	for _, one in kids do
		walk(items, objects, one[1], one[2], one[3], one[4], one[5], one[6], inside, `{path}.{name(one[1])}`, me)
	end
end

return function(guis: { any }, device: any): ({ any }, { any })
	local list = {}
	for i, g in guis do
		local there, keep = pcall(function()
			return g.Parent ~= nil and g.Enabled ~= false
		end)
		if there and keep then
			table.insert(list, { g = g, i = i })
		end
	end
	table.sort(list, function(a, b)
		local x, y = a.g.DisplayOrder, b.g.DisplayOrder
		return if x == y then a.i < b.i else x < y
	end)
	local items, objects = {}, {}
	local safe = device.safe or { left = 0, top = 0, right = 0, bottom = 0 }
	for _, one in list do
		local g = one.g
		local x, y, w, h = 0, 0, device.w, device.h
		if g.ScreenInsets ~= Enum.ScreenInsets.None then
			x, y, w, h = safe.left, safe.top, device.w - safe.left - safe.right, device.h - safe.top - safe.bottom
		end
		local kids = place(g, x, y, w, h, 1)
		table.sort(kids, function(a, b)
			return a[1].ZIndex < b[1].ZIndex
		end)
		local all = { x = 0, y = 0, w = device.w, h = device.h }
		for _, k in kids do
			walk(items, objects, k[1], k[2], k[3], k[4], k[5], k[6], all, `{g.Name}.{k[1].Name}`, 0)
		end
	end
	return items, objects
end
