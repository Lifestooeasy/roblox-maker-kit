--!strict
-- Filter.luau: text that a player has typed, made fit for others to read. SERVER ONLY.
--   local name = Filter.forAll("Fluffy", player.UserId)       nil: there was no answer. Then show nothing, never the text itself
-- Needed for everything that others can see and that you have not written yourself: names of pets, signs, also those that come out of a save.
-- Not needed for the chat of Roblox, for your own words, and for a code that is only compared with a list.
local TextService = game:GetService("TextService")
local Filter = {}

function Filter.forAll(text: string, authorId: number): string?
	if text == "" then
		return nil
	end
	local ok, clean = pcall(function()
		return TextService:FilterStringAsync(text, authorId):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		warn(`[Filter] no answer: {clean}`)
		return nil
	end
	return clean
end

return Filter
