-- faults.luau: what is wrong on a screen, from the boxes of ../dry-look/layout.luau. faults(items, device) -> { { kind, path, text } }
-- The kinds: "over" (something lies over letters), "letters" (letters on letters), "edge" (letters stick out of what they stand on, or cross
-- the edge of a bar), "cut" (letters cut off or off the screen), "small" (a touch area under 44), "close" (buttons overlap or under 8 apart),
-- "roblox" (under Roblox's own buttons). Letter widths are estimates: what is within 2 points passes.
local TOUCH, APART, SLACK, DECORATION = 44, 8, 2, 8

local function rect(x, y, w, h)
	return { l = x, t = y, r = x + w, b = y + h }
end
local function box(it: any)
	return rect(it.x, it.y, it.w, it.h)
end
local function letters(it: any) -- the letters themselves: lower than the line they stand in
	local b = it.text.box
	return rect(b.x, b.y + b.h * 0.12, b.w, b.h * 0.76)
end
local function hits(a, b) -- they share more than the slack, both ways
	return math.min(a.r, b.r) - math.max(a.l, b.l) > SLACK and math.min(a.b, b.b) - math.max(a.t, b.t) > SLACK
end
local function holds(a, b) -- b lies in a
	return b.l >= a.l - SLACK and b.t >= a.t - SLACK and b.r <= a.r + SLACK and b.b <= a.b + SLACK
end
local function filled(it: any): boolean
	return it.bg.alpha >= 0.3 or it.image ~= nil or it.viewport == true or (it.stroke ~= nil and it.stroke.alpha >= 0.5)
end

return function(items: { any }, device: any): { any }
	local found = {}
	local function say(kind: string, it: any, text: string)
		table.insert(found, { kind = kind, path = it.path, text = text })
	end
	local function under(i: number, j: number): boolean -- item i lies inside item j
		local p = items[i].parent
		while p and p > 0 do
			if p == j then
				return true
			end
			p = items[p].parent
		end
		return false
	end
	local function screenSized(it): boolean
		return it.w >= device.w * 0.85 and it.h >= device.h * 0.85
	end
	-- What a pop-up covers is not looked at: everything before the last layer as large as the screen that takes taps.
	local first = 1
	for i, it in items do
		if it.button and screenSized(it) then
			first = i
		end
	end
	local function seen(it): boolean -- inside what clips it, at least partly
		local c = it.clip
		return hits(box(it), rect(c.x, c.y, c.w, c.h))
	end

	local whole = rect(0, 0, device.w, device.h)
	local roblox = {}
	if device.bar then
		for _, x in { 10, 62 } do
			table.insert(roblox, rect((device.safe and device.safe.left or 0) + x, (device.safe and device.safe.top or 0) + 7, 44, 44))
		end
	end

	local texts, buttons = {}, {}
	for i = first, #items do
		local it = items[i]
		if it.text and it.text.alpha >= 0.3 and seen(it) then
			table.insert(texts, i)
		end
		if it.button and not screenSized(it) and seen(it) then
			table.insert(buttons, i)
		end
	end

	for _, i in texts do
		local it = items[i]
		local mine = letters(it)
		local word = table.concat(it.text.lines, " ")
		if not holds(whole, mine) then
			say("cut", it, `"{word}" runs off the screen`)
		elseif not holds(rect(it.clip.x, it.clip.y, it.clip.w, it.clip.h), mine) then
			-- in a list that scrolls, what is below the fold is reached by scrolling: only the sides count
			local scrolls = false
			local p = i
			while p > 0 do
				scrolls = scrolls or items[p].scrolls == true
				p = items[p].parent
			end
			if not scrolls or mine.l < it.clip.x - SLACK or mine.r > it.clip.x + it.clip.w + SLACK then
				say("cut", it, `"{word}" is cut off by {it.clip.by or "the screen"}`)
			end
		end
		local cx, cy = (mine.l + mine.r) / 2, (mine.t + mine.b) / 2
		local plate, held, crossed = nil, false, nil
		for j = first, i do
			local o = items[j]
			if filled(o) and not screenSized(o) and seen(o) and math.min(o.w, o.h) >= DECORATION then
				local b = box(o)
				if cx > b.l and cx < b.r and cy > b.t and cy < b.b then
					plate = o
					if holds(b, mine) then
						held, crossed = true, nil -- it stands on this one: what is drawn under it does not matter
					end
				elseif j ~= i and hits(b, mine) and not under(i, j) then
					crossed = o
				end
			end
		end
		if plate and not held then
			say("edge", it, `"{word}" sticks out of {plate.path}`)
		elseif crossed then
			say("edge", it, `"{word}" crosses the edge of {crossed.path}`)
		end
		for j = i + 1, #items do
			local o = items[j]
			if filled(o) and not under(j, i) and seen(o) and hits(box(o), mine) then
				say("over", it, `{o.path} lies over "{word}"`)
				break
			end
		end
		for _, j in texts do
			if j > i and hits(mine, letters(items[j])) then
				say("letters", it, `"{word}" and "{table.concat(items[j].text.lines, " ")}" lie on each other`)
			end
		end
		for _, r in roblox do
			if hits(r, mine) then
				say("roblox", it, `"{word}" is under one of Roblox's own buttons`)
				break
			end
		end
	end

	for n, i in buttons do
		local it = items[i]
		if device.touch and (it.w < TOUCH - 0.5 or it.h < TOUCH - 0.5) then
			say("small", it, string.format("a touch area of %d x %d, under %d", math.round(it.w), math.round(it.h), TOUCH))
		end
		for _, r in roblox do
			if hits(r, box(it)) then
				say("roblox", it, "a button under one of Roblox's own buttons")
				break
			end
		end
		for m = n + 1, #buttons do
			local j = buttons[m]
			if not under(j, i) and not under(i, j) then
				local a, b = box(it), box(items[j])
				local x, y = math.max(a.l - b.r, b.l - a.r), math.max(a.t - b.b, b.t - a.b)
				local gap = if x > 0 and y > 0 then math.sqrt(x * x + y * y) else math.max(x, y)
				if gap < APART - 0.5 then
					say("close", it, if gap < 0 then `overlaps {items[j].path}` else `only {math.round(gap)} points from {items[j].path}`)
				end
			end
		end
	end
	return found
end
