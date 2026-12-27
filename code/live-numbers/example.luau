-- lune run live-numbers/example
local Live = require("./src/Live")

local outside: { [string]: any } = { ["coins.press"] = 5, ["event.on"] = true } -- in Roblox: require("./FromConfigs") instead of this table
local live = Live.new({
	["coins.press"] = { value = 1, least = 1, most = 100 },
	["event.on"] = { value = false },
}, function(key)
	return outside[key]
end)

print("changed:", table.concat(live:refresh(), ", "), "a press gives", live:get("coins.press"))
outside["coins.press"] = 50000 -- three zeros too many
live:refresh()
print("a press gives", live:get("coins.press"))
