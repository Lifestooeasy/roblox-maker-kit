--!strict
-- FromConfigs.luau: reads a live number from ConfigService. SERVER ONLY. Set the values on the Creator Hub, under Configs, with the same keys.
local ConfigService = game:GetService("ConfigService")

local snapshot: ConfigSnapshot? = nil
local again = 0 -- after a failure: when to ask next. One failure is enough for all the keys of one round

local function load(): ConfigSnapshot
	if os.clock() < again then
		error("the configs did not load a moment ago", 0)
	end
	again = os.clock() + 10
	local got = ConfigService:GetConfigAsync() -- yields
	if got.Error ~= Enum.ConfigSnapshotErrorState.None then
		error(`the configs did not load: {got.Error.Name}`, 0) -- Live keeps what it had
	end
	return got
end

return function(key: string): any
	local now = snapshot or load()
	snapshot = now
	if now.Outdated then
		now:Refresh()
	end
	return now:GetValue(key)
end
