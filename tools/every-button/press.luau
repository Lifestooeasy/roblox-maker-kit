-- press.luau: finds every button of a screen by itself and presses it. Used by check.luau; by itself:
--   local all = Press.buttons(play)                    every button that shows: { { path, object, x, y, w, h, over?, off?, behind?, back?, inner? } }
--   local found = Press.one(open, path, options)       opens the screen anew, presses this one, says what is wrong with it
--   local found = Press.stranger(open, seed, taps)     somebody who presses whatever is there
-- `open` is a function that gives a fresh play of ../dry-look (Stage.open).
local Press = {}

Press.SIGN = 0.3 -- seconds: by then something has to change that a player sees
Press.SMALL = 44 -- points: the least a finger needs, on touch screens

local function first(message: any): string -- without the lines that say who called whom
	return string.split(tostring(message), "\n")[1]
end

local function dice(seed: number): (number) -> number
	local state = (seed * 7919 + 13) % 2147483647
	return function(most: number): number
		state = state * 48271 % 2147483647
		return state % most + 1
	end
end

local function shown(it: any): (number, number, number, number) -- the part of it that is not cut off
	local c = it.clip
	local l, t = math.max(it.x, c.x), math.max(it.y, c.y)
	return l, t, math.max(0, math.min(it.x + it.w, c.x + c.w) - l), math.max(0, math.min(it.y + it.h, c.y + c.h) - t)
end

function Press.buttons(play: any): { any }
	local items = play.items()
	local objects = play.objects
	local list = {}
	for i, it in items do
		if it.button then
			local x, y, w, h = shown(it)
			if w >= 2 and h >= 2 then
				local safe = play.device.safe -- a sheet may end at the notch
				local wide, high = (play.device.w - safe.left - safe.right) * 0.9, (play.device.h - safe.top - safe.bottom) * 0.9
				local one: any = { back = w >= wide and h >= high, -- the dark sheet behind a window: it only takes taps
					path = it.path, object = objects[i], x = x, y = y, w = w, h = h, off = objects[i].Interactable == false }
				-- what lies on top at its middle and takes the tap? In Roblox: a button, or anything with Active
				local mx, my = x + w / 2, y + h / 2
				for j = #items, i + 1, -1 do
					local o = items[j]
					local ox, oy, ow, oh = shown(o)
					if (o.button or o.active) and mx > ox and mx < ox + ow and my > oy and my < oy + oh then
						if string.sub(o.path, 1, #it.path + 1) ~= it.path .. "/" and string.sub(o.path, 1, #it.path + 1) ~= it.path .. "." then
							one.over = o.path
							one.behind = ow >= wide and oh >= high -- a window is open: nobody expects to reach this one
						elseif o.button then
							one.inner = true -- a button inside this one: that one is pressed by itself
						end
						break
					end
				end
				table.insert(list, one)
			end
		end
	end
	return list
end

-- All a player can see, as one text: where things are, how large, their colours and words.
function Press.look(play: any): string
	local rows = {}
	for _, it in play.items() do
		local bg = it.bg
		local text = if it.text then table.concat(it.text.lines, " ") else ""
		local _, _, w, h = shown(it)
		if w > 0 and h > 0 then
			local color = if type(bg.color) == "table" then table.concat(bg.color, ",") else tostring(bg.color)
			table.insert(rows, string.format("%s %.0f %.0f %.0f %.0f %s %.2f %s %s", it.path, it.x, it.y, it.w, it.h, color, bg.alpha, text, if it.image then it.image.id else ""))
		end
	end
	return table.concat(rows, "\n")
end

local function find(play: any, path: string): any
	for _, one in Press.buttons(play) do
		if one.path == path then
			return one
		end
	end
	return nil
end

-- options.counts: { coins = function(world) return number end }: what two quick taps must not change more than one tap does
function Press.one(open: () -> any, path: string, options: any?): { { kind: string, text: string } }
	local found = {}
	local function say(kind: string, text: string)
		table.insert(found, { kind = kind, text = text })
	end
	local play = open()
	local it = find(play, path)
	if not it or it.off or it.inner or it.behind or it.back then
		return found
	end
	if it.over then
		say("covered", `{it.over} lies over it and takes the tap`)
	end
	if play.device.touch and (it.w < Press.SMALL or it.h < Press.SMALL) then
		say("small", string.format("%.0f x %.0f points; a finger needs %d", it.w, it.h, Press.SMALL))
	end
	-- a screen can move by itself: the same moment without the tap is what it is held against.
	-- One after the other: two worlds at the same time get in each other's way
	local function run(taps: number): (string, any)
		local own = open()
		local errors = #own.errors
		for n = 1, taps do
			local now = find(own, path)
			if now then
				own.world.press(now.object)
			end
			own.step(if n < taps then 0.05 else Press.SIGN)
		end
		if taps == 0 then
			own.step(Press.SIGN)
		end
		local seen = Press.look(own)
		own.step(2)
		for i = errors + 1, #own.errors do
			if taps == 1 then
				say("error", first(own.errors[i]))
			end
		end
		return seen, own.world
	end
	local counts = options and options.counts or {}
	local function count(world: any): { [string]: number }
		local all = {}
		for name, of in counts do
			all[name] = of(world)
		end
		return all
	end
	local still, untouched = run(0)
	local none = count(untouched)
	local after, once = run(1)
	if after == still then
		say("dead", `nothing changes within {Press.SIGN} s`)
	end
	if next(counts) then
		local one = count(once)
		local _, double = run(2)
		for name, two in count(double) do
			if one[name] ~= none[name] and two ~= one[name] then
				say("twice", `{name}: {none[name]} without a tap, {one[name]} after one, {two} after two quick ones`)
			end
		end
	end
	return found
end

-- The player who does not obey: presses anything there is, at any time. Same seed, same player.
function Press.stranger(open: () -> any, seed: number, taps: number): { { kind: string, text: string } }
	local play, random = open(), dice(seed)
	local way = {}
	for _ = 1, taps do
		local free = {}
		for _, one in Press.buttons(play) do
			if not one.over and not one.off and not one.inner then
				table.insert(free, one)
			end
		end
		if #free == 0 then
			play.step(12) -- the longest a screen may hold somebody
			if #Press.buttons(play) == 0 then
				return { { kind = "stuck", text = `no button for 12 s after: {table.concat(way, " > ")}` } }
			end
			continue
		end
		local one = free[random(#free)]
		table.insert(way, one.path)
		play.world.press(one.object)
		play.step(({ 0.05, 0.3, 1, 3 })[random(4)])
		if #play.errors > 0 then
			return { { kind = "error", text = `{first(play.errors[1])} after: {table.concat(way, " > ")}` } }
		end
	end
	return {}
end

return Press
