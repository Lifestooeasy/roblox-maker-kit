--!strict
-- TopLists.luau: the best ten of all players, and of somebody's friends. SERVER ONLY.
--   local top = TopLists.new(DataStoreService:GetOrderedDataStore("TopCoins"))
--   top.put(userId, 1234)       as often as you like: it is written once a minute, by top.write()
--   top.write()                 once a minute, and when the server stops
--   top.global()                { { rank = 1, userId = 7, name = "Ana", value = 1234 }, ... }     asked again after a minute at the earliest
--   top.friends(player)         the same, of their friends and themselves
-- The key is the user id and nothing else: that is what Roblox needs to show the list by itself (see the README).
local UserService = game:GetService("UserService")
local TopLists = {}

export type Place = { rank: number, userId: number, name: string, value: number }
local FRESH = 60 -- seconds a list is good for
local MANY = 100 -- keys in one question, Roblox takes no more

function TopLists.new(store: any, size: number?)
	local most = size or 10
	local open: { [number]: number } = {} -- not written yet
	local kept: { [any]: { at: number, list: { Place } } } = {}
	local top = {}

	local function named(rows: { { userId: number, value: number } }): { Place }
		table.sort(rows, function(a, b)
			return a.value > b.value
		end)
		local ids, names, list = {}, {}, {}
		for i = 1, math.min(most, #rows) do
			table.insert(ids, rows[i].userId)
		end
		if #ids > 0 then
			local ok, people = pcall(function()
				return UserService:GetUserInfosByUserIdsAsync(ids)
			end)
			if ok then
				for _, person in people do
					names[person.Id] = person.DisplayName
				end
			end
		end
		for i, id in ids do
			list[i] = { rank = i, userId = id, name = names[id] or "Player", value = rows[i].value }
		end
		return list
	end
	-- What was asked a moment ago is good enough; when there is no answer the old list stays.
	local function ask(who: any, fresh: () -> { { userId: number, value: number } }): { Place }
		local old = kept[who]
		if old and os.clock() - old.at < FRESH then
			return old.list
		end
		local ok, list = pcall(function()
			return named(fresh())
		end)
		if not ok then
			warn(`[TopLists] no answer: {list}`)
			list = if old then old.list else {}
		end
		kept[who] = { at = os.clock(), list = list }
		return list
	end

	function top.put(userId: number, value: number)
		if value == value and value >= 0 then
			open[userId] = math.floor(math.min(value, 2 ^ 53)) -- only whole numbers can be put in order
		end
	end

	function top.write()
		for userId, value in table.clone(open) do
			local ok, why = pcall(function()
				store:SetAsync(tostring(userId), value)
			end)
			if not ok then
				warn(`[TopLists] not written, the next round tries again: {why}`)
			elseif open[userId] == value then
				open[userId] = nil
			end
		end
	end

	function top.global(): { Place }
		return ask("all", function()
			local rows = {}
			for _, row in store:GetSortedAsync(false, most):GetCurrentPage() do
				table.insert(rows, { userId = tonumber(row.key) or 0, value = row.value })
			end
			return rows
		end)
	end

	function top.friends(player: Player): { Place }
		return ask(player.UserId, function()
			local ids: { number } = (player :: any):GetFriendsWhoPlayedAsync() -- only those who have been in this game
			table.insert(ids, player.UserId)
			local rows = {}
			for from = 1, #ids, MANY do
				local keys = {}
				for i = from, math.min(from + MANY - 1, #ids) do
					table.insert(keys, tostring(ids[i]))
				end
				for key, found in store:BatchGetAsync(keys) do
					table.insert(rows, { userId = tonumber(key) or 0, value = found.value })
				end
			end
			return rows
		end)
	end

	function top.forget(userId: number) -- when they leave; what is not written yet stays until it is
		kept[userId] = nil
	end

	return top
end

return TopLists
