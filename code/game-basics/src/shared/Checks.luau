--!strict
-- Checks.luau: is what a device has sent what it should be? Anyone can send anything, so ask before you use it. No Roblox in here.
--   Checks.text(20)          a text of 1 to 20 letters          Checks.yes        true or false
--   Checks.whole(1, 99)      a whole number from 1 to 99        Checks.oneOf({ "Red", "Blue" })
--   Checks.number(0, 1)      any number from 0 to 1             Checks.maybe(check)    this, or nothing
--   Checks.any               not looked at here: then look at it yourself
local Checks = {}

export type Check = (value: any) -> boolean

function Checks.text(most: number): Check
	return function(value)
		if type(value) ~= "string" or #value > most * 4 then -- a letter takes up to 4 bytes
			return false
		end
		local letters = utf8.len(value) -- nil: broken letters, which no data store takes
		return letters ~= nil and letters >= 1 and letters <= most
	end
end

function Checks.number(least: number, most: number): Check
	return function(value) -- "not a number" (0/0) is equal to nothing, not even to itself, and is in no range
		return type(value) == "number" and value == value and value >= least and value <= most
	end
end

function Checks.whole(least: number, most: number): Check
	local number = Checks.number(least, most)
	return function(value)
		return number(value) and value % 1 == 0
	end
end

function Checks.yes(value: any): boolean
	return type(value) == "boolean"
end

function Checks.any(value: any): boolean
	return value ~= nil
end

function Checks.oneOf(list: { any }): Check
	return function(value)
		return value ~= nil and table.find(list, value) ~= nil
	end
end

function Checks.maybe(check: Check): Check
	return function(value)
		return value == nil or check(value)
	end
end

-- The place of the first value that does not fit, or nil when all do.
function Checks.wrong(checks: { [number]: Check }, values: { [number]: any }): number?
	for i = 1, #checks do
		if not checks[i](values[i]) then
			return i
		end
	end
	return nil
end

return Checks
