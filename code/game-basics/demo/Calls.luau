--!strict
-- Calls.luau: every call of this game, for both sides. A new call: one more row, and nothing else to set up.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("shared")
local Checks = (require :: any)(shared:WaitForChild("Checks"))
local Remotes = (require :: any)(shared:WaitForChild("Remotes"))

return Remotes.new({
	-- from a device to the server
	press = { most = 12 },
	setting = { Checks.text(20), Checks.any }, -- the server looks at the value with Settings.put
	daily = { most = 2 },
	playtime = { most = 2 },
	code = { Checks.text(30), most = 1 }, -- slow on purpose: nobody guesses codes at one a second
	group = { most = 1 },
	top = { Checks.oneOf({ "global", "friends" }), most = 2 },
	-- from the server to a device
	toast = {},
	list = {},
})
