--!strict
-- Rests.luau: how often a sound may come. The tenth "ding" in a second is noise. No Roblox in here.
--   local rests = Rests.new(os.clock)
--   local loud = rests.own("coin")          what the player did: 1, softer (0.6) when it comes again at once, 0 = not now
--   local loud = rests.other("horn")        what happens by itself (cars, other players): each name rests, and only so many a minute altogether
--   if loud > 0 then sounds.play(...) end
local Rests = { AGAIN = 0.35, SOFT = 0.6, OWN = 0.06, REST = 6, MINUTE = 10 } -- seconds; loudness; seconds; seconds; sounds a minute

function Rests.new(clock: () -> number)
	local last: { [string]: number } = {}
	local lately: { number } = {}
	local rests = {}
	function rests.own(name: string): number
		local now = clock()
		local since = now - (last[name] or -math.huge)
		if since < Rests.OWN then
			return 0
		end
		last[name] = now
		return if since < Rests.AGAIN then Rests.SOFT else 1
	end
	function rests.other(name: string): number
		local now = clock()
		while lately[1] and now - lately[1] >= 60 do
			table.remove(lately, 1)
		end
		if now - (last[name] or -math.huge) < Rests.REST or #lately >= Rests.MINUTE then
			return 0
		end
		last[name] = now
		table.insert(lately, now)
		return 1
	end
	return rests
end
return Rests
