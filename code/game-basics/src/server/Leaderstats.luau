--!strict
-- Leaderstats.luau: the list at the top right that everybody sees. SERVER ONLY.
--   local board = Leaderstats.new({
--       { name = "Coins", from = function(saved) return saved.coins end, short = Letters.short },     as a short text: 12.4K
--       { name = "Wins", from = function(saved) return saved.wins end, first = true },                 as a number; the first column
--   })
--   board.show(player, saved)       when they have come, and after every change
local Leaderstats = {}

export type Column = { name: string, from: (saved: any) -> number, short: ((value: number) -> string)?, first: boolean? }

function Leaderstats.new(columns: { Column })
	local board = {}
	function board.show(player: Player, saved: any)
		local folder = player:FindFirstChild("leaderstats")
		local list: Instance = folder or Instance.new("Folder")
		for _, column in columns do
			local value: any = list:FindFirstChild(column.name)
			if not value then
				value = Instance.new(if column.short then "StringValue" else "IntValue")
				value.Name = column.name
				if column.first then
					local first = Instance.new("BoolValue")
					first.Name, first.Value, first.Parent = "IsPrimary", true, value
				end
				value.Parent = list
			end
			local number = column.from(saved)
			value.Value = if column.short then column.short(number) else math.floor(number)
		end
		if not folder then
			list.Name = "leaderstats" -- exactly this name, in small letters, or Roblox shows nothing
			list.Parent = player
		end
	end
	return board
end

return Leaderstats
