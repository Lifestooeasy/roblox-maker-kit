--!strict
-- Numeric GUI checks over plain node tables. Pure (no Instances), so it runs in Lune tests and in Studio.
-- gui_probe.luau turns live GuiObjects into these nodes; anything this module can answer never needs a screenshot.
--
-- node = { path, class, x, y, w, h, visible, interactive, zkey, fullBleed?(intentional backdrop: exempt from off_edge/offscreen),
--          text?, textFits?, textBoundsX?, textBoundsY?, textPx?, textColor?{r,g,b}, bgColor?{r,g,b},
--          strokeColor?{r,g,b}, image?, imageLoaded?, clip?{x,y,w,h}, ancestors?{[path]=true} }
-- ctx  = { viewport={x,y}, safe={x,y,w,h}?, minTouchPx?, minTextPx?, minContrast?, touch? }
local Checks = {}

local function lin(c: number): number
	return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
end
function Checks.luminance(c: any): number
	return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b)
end
function Checks.contrast(a: any, b: any): number
	local la, lb = Checks.luminance(a), Checks.luminance(b)
	if la < lb then
		la, lb = lb, la
	end
	return (la + 0.05) / (lb + 0.05)
end

local function area(r: any): number
	return math.max(0, r.w) * math.max(0, r.h)
end
local function intersect(a: any, b: any)
	local x1, y1 = math.max(a.x, b.x), math.max(a.y, b.y)
	local x2, y2 = math.min(a.x + a.w, b.x + b.w), math.min(a.y + a.h, b.y + b.h)
	return { x = x1, y = y1, w = x2 - x1, h = y2 - y1 }
end
local function inside(a: any, b: any, tol: number): boolean
	return a.x >= b.x - tol and a.y >= b.y - tol and a.x + a.w <= b.x + b.w + tol and a.y + a.h <= b.y + b.h + tol
end
local function r1(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

function Checks.run(nodes: { any }, ctx: any)
	local vp = ctx.viewport
	local screen = { x = 0, y = 0, w = vp.x, h = vp.y }
	local minTouch = ctx.minTouchPx or (if ctx.touch then 36 else 0)
	local minText = ctx.minTextPx or 11
	local minContrast = ctx.minContrast or 3.0
	local issues, counts = {}, {}
	local function add(check: string, path: string, detail: any)
		counts[check] = (counts[check] or 0) + 1
		if #issues < (ctx.maxIssues or 40) then
			table.insert(issues, { check = check, path = path, detail = detail })
		end
	end
	local live = {}
	for _, n in nodes do
		if n.visible and n.w > 0 and n.h > 0 then
			table.insert(live, n)
		end
	end
	for _, n in live do
		local rect = { x = n.x, y = n.y, w = n.w, h = n.h }
		if n.fullBleed then
			-- intentional full-bleed backdrop under a ScreenInsets.None gui: may extend past the screen edge
		elseif not inside(rect, screen, 1) then
			local vis = area(intersect(rect, screen)) / area(rect)
			add(if vis <= 0 then "offscreen" else "off_edge", n.path, { visible = r1(vis), rect = { r1(n.x), r1(n.y), r1(n.w), r1(n.h) } })
		elseif n.interactive and ctx.safe and not inside(rect, ctx.safe, 1) then
			add("outside_safe_area", n.path, { rect = { r1(n.x), r1(n.y), r1(n.w), r1(n.h) } })
		end
		if n.clip and not inside(rect, n.clip, 1) and area(intersect(rect, n.clip)) > 0 then
			add("clipped_by_parent", n.path, { visible = r1(area(intersect(rect, n.clip)) / area(rect)) })
		end
		if n.interactive and minTouch > 0 and (n.w < minTouch or n.h < minTouch) then
			add("small_touch_target", n.path, { w = r1(n.w), h = r1(n.h), min = minTouch })
		end
		if n.text and n.text ~= "" then
			if n.textFits == false
				or (n.textBoundsX and n.textBoundsX > n.w + 1)
				or (n.textBoundsY and n.textBoundsY > n.h + 1)
			then
				add("text_truncated", n.path, { text = string.sub(n.text, 1, 40), bounds = { n.textBoundsX, n.textBoundsY }, size = { r1(n.w), r1(n.h) } })
			end
			if n.textPx and n.textPx < minText then
				add("text_too_small", n.path, { px = r1(n.textPx), min = minText })
			end
			if n.textColor and n.bgColor then
				local c = Checks.contrast(n.textColor, n.bgColor)
				if n.strokeColor then
					-- a solid outline around the glyphs carries legibility on busy/bright backgrounds
					c = math.max(c, Checks.contrast(n.textColor, n.strokeColor))
				end
				if c < minContrast then
					add("low_contrast", n.path, { ratio = r1(c), min = minContrast })
				end
			end
		end
		if n.image ~= nil and n.image == "" then
			add("missing_image", n.path, nil)
		elseif n.imageLoaded == false then
			add("image_not_loaded", n.path, { image = n.image })
		end
	end
	-- Overlaps: interactive vs interactive, and text vs text, ignoring ancestor/descendant pairs.
	for i = 1, #live do
		local a = live[i]
		for j = i + 1, #live do
			local b = live[j]
			local kind = if a.interactive and b.interactive then "overlap_buttons"
				elseif (a.text and a.text ~= "") and (b.text and b.text ~= "") then "overlap_text"
				else nil
			if kind then
				local related = (a.ancestors and a.ancestors[b.path]) or (b.ancestors and b.ancestors[a.path])
				if not related then
					local ov = area(intersect(a, b))
					local small = math.min(area(a), area(b))
					if ov > 4 and ov / small > 0.05 then
						add(kind, a.path .. " x " .. b.path, { frac = r1(ov / small * 100) / 100 })
					end
				end
			end
		end
	end
	local total = 0
	for _, v in counts do
		total += v
	end
	return { ok = total == 0, nodes = #live, issueCount = total, counts = counts, issues = issues }
end

return Checks
