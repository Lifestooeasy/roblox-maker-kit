--!strict
-- RobloxStore.luau: the plain data store of Roblox. SERVER ONLY. Good enough to begin with; see "Before real players come" in the README.
local DataStoreService = game:GetService("DataStoreService")

return {
	new = function(name: string)
		local store = DataStoreService:GetDataStore(name)
		return {
			read = function(key: string): any
				return (store:GetAsync(key))
			end,
			write = function(key: string, saved: any)
				local newer = false
				store:UpdateAsync(key, function(old: any): any
					newer = type(old) == "table" and type(old.v) == "number" and old.v > saved.v
					return if newer then nil else saved -- nil: nothing is written
				end)
				if newer then
					error("a newer server has written this save", 0)
				end
			end,
		}
	end,
}
