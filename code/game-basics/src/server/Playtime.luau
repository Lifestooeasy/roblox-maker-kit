--!strict
-- Playtime.luau: rewards for the minutes played today, one after the other. SERVER ONLY: the server counts, not the device. No Roblox in here.
--   local playtime = Playtime.new({ { minutes = 5, reward = 50 }, { minutes = 15, reward = 150 } })
--   playtime.tick(saved, 10, os.time())        every ten seconds, for everybody
--   playtime.look(saved, os.time())            { ready = true, wait = 0 }: may they take the next one, seconds until then (nil: had all of today's)
--   local reward = playtime.claim(saved, os.time())
local Playtime = {}
local DAY = 24 * 60 * 60

export type Row = { minutes: number, reward: any }
type Mine = { day: number, seconds: number, had: number }

function Playtime.new(rows: { Row })
	for i = 2, #rows do
		if rows[i].minutes <= rows[i - 1].minutes then
			error(`reward {i} needs more minutes than the one before it`, 2)
		end
	end
	local function today(saved: any, now: number): Mine -- a new day begins at zero
		local mine: Mine? = saved.playtime
		if not mine or mine.day < now // DAY then
			mine = { day = now // DAY, seconds = 0, had = 0 }
			saved.playtime = mine
		end
		return mine :: Mine
	end

	local playtime = {}
	function playtime.tick(saved: any, seconds: number, now: number)
		today(saved, now).seconds += seconds
	end
	function playtime.look(saved: any, now: number): { ready: boolean, wait: number? }
		local mine = today(saved, now)
		local row = rows[mine.had + 1]
		local wait = if row then math.max(0, row.minutes * 60 - mine.seconds) else nil
		return { ready = wait == 0, wait = wait }
	end
	function playtime.claim(saved: any, now: number): any
		if not playtime.look(saved, now).ready then
			return nil
		end
		local mine = today(saved, now)
		mine.had += 1
		return rows[mine.had].reward
	end
	return playtime
end

return Playtime
