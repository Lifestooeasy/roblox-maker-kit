--!strict
-- Daily.luau: a reward for each day, and a better one for coming back day after day. SERVER ONLY. No Roblox in here.
--   local reward, streak = Daily.claim(saved, os.time(), { 100, 150, 200, 500 })     nil: they have had today's
--   Daily.look(saved, os.time())        { ready = true, streak = 3, wait = 0 }: may they, what day would it be, seconds until the next one
-- A day begins at midnight UTC, for everybody at the same moment. After the last reward it starts from the first again.
local Daily = {}
local DAY = 24 * 60 * 60

export type Look = { ready: boolean, streak: number, wait: number }

function Daily.look(saved: any, now: number): Look
	local mine, today = saved.daily or { day = 0, streak = 0 }, now // DAY
	if today <= mine.day then -- "<": the clock of this server is a little behind that of the last one
		return { ready = false, streak = mine.streak, wait = (mine.day + 1) * DAY - now }
	end
	return { ready = true, streak = if today == mine.day + 1 then mine.streak + 1 else 1, wait = 0 }
end

function Daily.claim(saved: any, now: number, rewards: { any }): (any, number)
	local look = Daily.look(saved, now)
	if not look.ready then
		return nil, look.streak
	end
	saved.daily = { day = now // DAY, streak = look.streak }
	return rewards[(look.streak - 1) % #rewards + 1], look.streak
end

return Daily
