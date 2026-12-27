--!strict
-- Draws.luau: a box with chances, and a promise ("a rare one within 10"). The list the player sees and the roll itself come from the same function, `odds`.
-- Roll on the SERVER only. No Roblox in here, so it can be tested in a terminal.
local Draws = {}

export type Chance = { id: string, percent: number }
export type Box = {
	chances: { Chance }, -- from the most common to the best; together 100
	sure: { id: string, within: number }?, -- that one or a better one comes at the latest with so many boxes
}

-- What is wrong with a box, or nil. Call it once when the server starts.
function Draws.problem(box: Box): string?
	local sum, there = 0, {} :: { [string]: boolean }
	for _, one in box.chances do
		if one.percent < 0 then
			return `{one.id}: a chance below 0`
		elseif there[one.id] then
			return `{one.id} is in the box twice`
		end
		there[one.id] = true
		sum += one.percent
	end
	if math.abs(sum - 100) > 1e-6 then
		return `the chances add up to {sum}, not to 100`
	elseif box.sure and not there[box.sure.id] then
		return `{box.sure.id} is promised and not in the box`
	elseif box.sure and box.sure.within < 1 then
		return "a promise needs at least one box"
	end
	return nil
end

-- The chances of the NEXT box. misses: how many this player has opened in a row without what is promised.
function Draws.odds(box: Box, misses: number): { Chance }
	local sure = box.sure
	if not sure or misses + 1 < sure.within then
		return box.chances
	end
	local out: { Chance }, good, sum = {}, false, 0
	for _, one in box.chances do
		good = good or one.id == sure.id
		table.insert(out, { id = one.id, percent = if good then one.percent else 0 })
		sum += if good then one.percent else 0
	end
	for _, one in out do
		one.percent = one.percent / sum * 100 -- among each other they keep their chances
	end
	return out
end

-- Opens one. draw: a number from 0 to below 1, from Random:NextNumber(). Returns what came and the new number of misses: save both together.
function Draws.roll(box: Box, misses: number, draw: number): (string, number)
	local odds = Draws.odds(box, misses)
	local left, got = draw * 100, #odds
	for i, one in odds do
		left -= one.percent
		if left < 0 then
			got = i
			break
		end
	end
	while odds[got].percent == 0 do -- only after a rounding error at the very end of the list
		got -= 1
	end
	local sure = box.sure
	local at = got
	for i, one in odds do
		at = if sure and one.id == sure.id then i else at
	end
	return odds[got].id, if sure and got >= at then 0 else misses + 1
end

-- How many boxes until the promise holds; 1 = the next one.
function Draws.left(box: Box, misses: number): number?
	return if box.sure then math.max(1, box.sure.within - misses) else nil
end

-- "12.5%", "0.05%": as many places as it takes, so that a small chance never reads as 0
function Draws.words(percent: number): string
	local places = if percent == 0 or percent >= 1 then 1 else math.ceil(-math.log10(percent)) + 1
	local text = string.format(`%.{places}f`, percent)
	return (if string.find(text, ".", 1, true) then string.gsub(string.gsub(text, "0+$", ""), "%.$", "") else text) .. "%"
end

return Draws
