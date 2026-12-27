--!strict
-- Codes.luau: words that give something, once for each player. SERVER ONLY: a list that lies in ReplicatedStorage can be read by everybody. No Roblox in here.
--   local codes = Codes.new({ WELCOME = { reward = 500 }, WINTER = { reward = 100, till = os.time({ year = 2030, month = 1, day = 1 }) } })
--   local reward, why = codes.redeem(saved, "welcome", os.time())       why: "unknown", "used", "over"
-- Take a code away by giving it a `till` that has gone by. Do not use the same word for a new gift: whoever had the old one would not get it.
local Codes = {}

export type Code = { reward: any, till: number? }

local function plain(typed: string): string -- " welcome " is as good as "WELCOME"
	local close = string.gsub(typed, "%s", "")
	return string.upper(close)
end

function Codes.new(list: { [string]: Code })
	for word, code in list do
		if word ~= plain(word) or word == "" then
			error(`the code "{word}" has to be in capital letters, without spaces`, 2)
		elseif code.reward == nil then
			error(`the code "{word}" gives nothing`, 2)
		end
	end
	local codes = {}
	function codes.redeem(saved: any, typed: string, now: number): (any, string?)
		local word = plain(typed)
		local code, used = list[word], saved.codes or {}
		if not code then
			return nil, "unknown"
		elseif used[word] then
			return nil, "used"
		elseif code.till and now >= code.till then
			return nil, "over"
		end
		used[word] = true
		saved.codes = used
		return code.reward, nil
	end
	return codes
end

return Codes
