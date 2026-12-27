--!strict
-- Limit.luau: no more than so many in one second, for each player and each kind of call. No Roblox in here.
--   local limit = Limit.new(os.clock)
--   if limit.ok(player, "buy", 5) then ... end        limit.forget(player)     when they leave
local Limit = {}

function Limit.new(clock: () -> number)
	local seen: { [any]: { [string]: { from: number, count: number } } } = {}
	local limit = {}

	function limit.ok(who: any, what: string, most: number): boolean
		local mine = seen[who] or {}
		seen[who] = mine
		local now, second = clock(), mine[what]
		if not second or now - second.from >= 1 then
			mine[what] = { from = now, count = 1 }
			return most >= 1
		end
		second.count += 1
		return second.count <= most
	end

	function limit.forget(who: any)
		seen[who] = nil
	end

	return limit
end

return Limit
