-- lune run tests/run small-faults     (from code/)
local rbx = require("@lune/roblox")
local T = require("../tests/harness")
local Roblox = require("../tests/roblox")
local Rests = require("./src/Rests")

local function begin(): (any, any)
	local world = Roblox.new()
	local folder = world.modules("small-faults/src")
	folder.Parent = world.game:GetService("ReplicatedStorage")
	return world, function(name) return world.require(folder[name]) end
end
T.it("the black field is hidden, also one that comes later, and only once", function()
	local world, get = begin()
	local gui, came = rbx.Instance.new("Folder"), nil
	gui.Parent = world.game:GetService("ReplicatedStorage")
	local seen = setmetatable({}, { __index = function(_, k) -- the stand-in has no DescendantAdded
		if k == "DescendantAdded" then return { Connect = function(_, fn) came = fn; return {} end } end
		return function(_, ...) return gui[k](gui, ...) end
	end })
	local function field(name) local f = rbx.Instance.new("Frame"); f.Name, f.Parent = name, gui; return f end
	local first, other = field("DynamicThumbstickFrame"), field("Mine")
	get("StickRoom").watch(seen)
	get("StickRoom").watch(seen)
	T.eq(#first:GetChildren(), 1)
	T.eq(first.Clear.Transparency.Keypoints[1].Value, 1)
	T.eq(#other:GetChildren(), 0)
	local later = field("DynamicThumbstickFrame")
	came(later)
	T.ok(later:FindFirstChild("Clear"))
end)
T.it("screens stay after a fall", function()
	local world, get = begin()
	local gui, screen = rbx.Instance.new("Folder"), rbx.Instance.new("ScreenGui")
	gui.Parent = world.game:GetService("ReplicatedStorage")
	screen.ResetOnSpawn, screen.Parent = true, gui
	get("KeepScreens").start(gui)
	T.eq(screen.ResetOnSpawn, false)
	T.eq(world.game:GetService("StarterGui").ResetPlayerGuiOnSpawn, false)
end)
T.it("a sound that comes again and again", function()
	local now = 0
	local rests = Rests.new(function() return now end)
	T.eq(rests.own("coin"), 1)
	T.eq(rests.own("coin"), 0)
	now += 0.1
	T.eq(rests.own("coin"), 0.6)
	now += 1
	T.eq(rests.own("coin"), 1)
	local n = 0
	for i = 1, 590 do now += 0.1; n += rests.other("horn " .. i % 20) end
	T.eq(n, 10)
	now += 60
	T.eq(rests.other("horn 1") + rests.other("horn 1"), 1)
end)
return T.finish
