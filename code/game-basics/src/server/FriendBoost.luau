--!strict
-- FriendBoost.luau: more for everybody who plays together with friends. SERVER ONLY.
--   local boost = FriendBoost.new(0.1, 0.3)      10 percent for each friend on this server, 30 at most
--   boost.come(player)     boost.go(player)      joining and leaving
--   saved.coins += 5 * boost.of(player)          1, 1.1, 1.2 ...
-- Devices read player:GetAttribute("FriendBoost").
local FriendBoost = {}

function FriendBoost.new(each: number, most: number)
	local friends: { [Player]: { [Player]: boolean } } = {}
	local boost = {}

	local function count(player: Player): number
		local n, mine = 0, friends[player]
		if mine then
			for _ in mine do
				n += 1
			end
		end
		return n
	end
	function boost.of(player: Player): number
		return 1 + math.min(most, each * count(player))
	end
	local function show(player: Player)
		player:SetAttribute("FriendBoost", boost.of(player))
	end

	function boost.come(player: Player)
		friends[player] = {}
		for other in table.clone(friends) do
			if other ~= player then
				local ok, are = pcall(function()
					return player:IsFriendsWithAsync(other.UserId)
				end)
				if ok and are and friends[player] and friends[other] then -- both are still here
					friends[player][other], friends[other][player] = true, true
					show(other)
				end
			end
		end
		if friends[player] then
			show(player)
		end
	end

	function boost.go(player: Player)
		friends[player] = nil
		for other, theirs in friends do
			if theirs[player] then
				theirs[player] = nil
				show(other)
			end
		end
	end
	return boost
end

return FriendBoost
