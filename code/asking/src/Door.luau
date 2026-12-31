--!strict
-- Door.luau: how many requests of one player are let in: some at once, then so many a second, and never more than so many under way. No Roblox in here.
--   local door = Door.new(os.clock)                  one for each player; 12 at once, 6 a second. Other numbers: Door.new(os.clock, 3, 1)
--   if door.enter() then ... door.leave() end        leave() also when the work has failed
-- Why "under way" counts too: a request that waits for a data store costs little time and much room. Without this one device could start hundreds.
local Door = { AT_ONCE = 12, A_SECOND = 6 }

export type Door = { enter: () -> boolean, leave: () -> () }

function Door.new(clock: () -> number, atOnce: number?, aSecond: number?): Door
	local most, pace = atOnce or Door.AT_ONCE, aSecond or Door.A_SECOND
	local left, at, inside = most, clock(), 0 -- `left`: how many may come at once, as it was at the second `at`
	local door = {}
	function door.enter(): boolean
		local now = clock()
		left, at = math.min(most, left + (now - at) * pace), now
		if left < 1 or inside >= most then
			return false
		end
		left -= 1
		inside += 1
		return true
	end
	function door.leave()
		inside = math.max(0, inside - 1)
	end
	return door
end

return Door
