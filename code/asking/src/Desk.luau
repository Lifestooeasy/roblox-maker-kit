--!strict
-- Desk.luau: ONE entry for all requests of the devices, with limits. SERVER. No Roblox in here: you connect it to one RemoteFunction (README).
--   local desk = Desk.new({
--       buy = { checks = { isName }, run = function(player, name) return shop.buy(player, name) end },
--       top = { checks = {}, run = readTop, atOnce = 2, aSecond = 0.2 },        dear work gets a door of its own behind the common one
--   }, { clock = os.clock, warn = warn })
--   desk.ask(player, "buy", "Hat") -> true, what run returned   |   false, why: "unknown" "busy" "bad" "error"
--   desk.forget(player)            when they leave
-- checks: one function for each value, (value) -> boolean. A value too many is refused as well. They say that a value has the right KIND, not that it is allowed:
-- whether somebody can pay, `run` has to look up.
local Door = require("./Door")
local Desk = {}

export type Row = { checks: { (value: any) -> boolean }, run: (who: any, ...any) -> ...any, atOnce: number?, aSecond: number? }
export type Desk = { ask: (who: any, what: any, ...any) -> (boolean, ...any), forget: (who: any) -> () }

function Desk.new(rows: { [string]: Row }, env: { clock: () -> number, warn: ((text: string) -> ())? }): Desk
	local doors: { [any]: { [string]: Door.Door } } = {}
	local function doorOf(who: any, name: string, atOnce: number?, aSecond: number?): Door.Door
		local mine = doors[who] or {}
		doors[who] = mine
		local door = mine[name] or Door.new(env.clock, atOnce, aSecond)
		mine[name] = door
		return door
	end
	local desk = {}

	function desk.ask(who: any, what: any, ...: any): (boolean, ...any)
		local row = if type(what) == "string" then rows[what] else nil
		local common = doorOf(who, "") -- also a word nobody knows costs one
		if not common.enter() then
			return false, "busy"
		elseif not row then
			common.leave()
			return false, "unknown"
		end
		local given = table.pack(...)
		local fits = given.n <= #row.checks
		for i, check in row.checks do
			fits = fits and check(given[i]) == true
		end
		local own = if fits and (row.atOnce or row.aSecond) then doorOf(who, what, row.atOnce, row.aSecond) else nil
		if not fits or own and not own.enter() then
			common.leave()
			return false, if fits then "busy" else "bad"
		end
		local got = table.pack(pcall(row.run, who, ...))
		common.leave()
		if own then
			own.leave()
		end
		if not got[1] then
			if env.warn then
				env.warn(`{what}: {got[2]}`)
			end
			return false, "error" -- the device never learns what the error said
		end
		return true, table.unpack(got, 2, got.n)
	end

	function desk.forget(who: any)
		doors[who] = nil
	end
	return desk
end

return Desk
