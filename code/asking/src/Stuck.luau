--!strict
-- Stuck.luau: somebody presses the same again and again and nothing comes of it: that is where players are stuck. DEVICE. No Roblox in here.
--   local stuck = Stuck.new(os.clock, function(button, page) tell the server end)
--   stuck.tap(x, y, "Play", page, shows)      every touch or click: where, the name of the button under it (nil: none), the page, and what the screen shows
-- shows: any text that is another one when something has changed: page, number of visible buttons, length of their words, a count of answers. Leave out clocks and coins:
-- they change by themselves, and then nobody is ever stuck.
-- It says so after FOUR taps on one spot, or THREE on one button, within SPAN seconds, with the screen as it was. At most MOST times in a visit.
-- Do not ask it where fast taps are the game, nor while a show runs that people try to hurry along.
local Stuck = { FOUR = 4, THREE = 3, SPAN = 6, SPOT = 24, MOST = 3 }

type Row = { n: number, from: number, x: number, y: number, button: string?, page: string, shows: string }
export type Stuck = { tap: (x: number, y: number, button: string?, page: string, shows: string) -> () }

function Stuck.new(clock: () -> number, tell: (button: string, page: string) -> ()): Stuck
	local spot: Row?, press: Row?, said = nil, nil, 0
	local function count(row: Row?, same: boolean, now: number, x: number, y: number, button: string?, page: string, shows: string): Row
		if row and same and row.page == page and row.shows == shows and now - row.from <= Stuck.SPAN then
			row.n += 1
			return row
		end
		return { n = 1, from = now, x = x, y = y, button = button, page = page, shows = shows }
	end
	local stuck = {}
	function stuck.tap(x: number, y: number, button: string?, page: string, shows: string)
		if said >= Stuck.MOST then
			return
		end
		local now = clock()
		local a = count(spot, spot ~= nil and math.abs(x - spot.x) + math.abs(y - spot.y) <= Stuck.SPOT, now, x, y, button, page, shows)
		local b = if button then count(press, press ~= nil and press.button == button, now, x, y, button, page, shows) else nil
		spot, press = a, b
		if a.n >= Stuck.FOUR or b and b.n >= Stuck.THREE then
			spot, press, said = nil, nil, said + 1
			tell(button or "nothing", page)
		end
	end
	return stuck
end

return Stuck
