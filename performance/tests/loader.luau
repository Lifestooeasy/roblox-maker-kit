-- lune run tests/loader
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Plan = require("../code/LoaderPlan")

local failed, count = 0, 0
local function check(name: string, ok: boolean)
	count += 1
	if not ok then
		failed += 1
		print("FAIL " .. name)
	end
end
local function thing(id, x)
	return { id = id, x = x, z = 0, cost = { full = 6, far = 2 } }
end
local function settings(budget)
	return { full = 90, far = 320, gap = 12, budget = budget or 1000 }
end

-- THE SUMS
local row = { thing(1, 10), thing(2, 200), thing(3, 500) }
local want, used = Plan.plan(row, 0, 0, {}, settings())
check("near is full", want[1] == "full")
check("middle is far", want[2] == "far")
check("too far is not shown", want[3] == nil)
check("parts are added up", used == 8)

check("gap keeps full", Plan.plan({ thing(1, 95) }, 0, 0, { [1] = "full" }, settings())[1] == "full")
check("control: without it, far", Plan.plan({ thing(1, 95) }, 0, 0, {}, settings())[1] == "far")
check("past the gap it drops", Plan.plan({ thing(1, 103) }, 0, 0, { [1] = "full" }, settings())[1] == "far")
check("gap keeps a far one", Plan.plan({ thing(1, 330) }, 0, 0, { [1] = "far" }, settings())[1] == "far")

want, used = Plan.plan({ thing(1, 30), thing(2, 10), thing(3, 20) }, 0, 0, {}, settings(9))
check("budget: nearest is full", want[2] == "full")
check("budget: the next falls to far, the last to nothing", want[3] == "far" and want[1] == nil)
check("budget is never passed", used <= 9)
-- deliberately broken input
check("no budget shows nothing", next((Plan.plan(row, 0, 0, {}, settings(0)))) == nil)
check("a broken position is left out", Plan.plan({ thing(1, 0 / 0), thing(2, 5) }, 0, 0, {}, settings())[1] == nil)

check("freeing comes first", Plan.nextJob(row, 0, 0, { [3] = "far" }, { [1] = "full" }) == 3)
check("then the nearest", Plan.nextJob(row, 0, 0, {}, { [1] = "full", [2] = "far" }) == 1)
check("nothing to do", Plan.nextJob(row, 0, 0, { [1] = "full" }, { [1] = "full" }) == nil)

-- THE CLIENT SCRIPT, against a stand-in for Roblox
roblox.implementMethod("Model", "PivotTo", function() end) -- Lune has no PivotTo
local beat, press
local attributes = {}
local player = {
	GetAttribute = function(_, k) return attributes[k] end,
	SetAttribute = function(_, k, v) attributes[k] = v end,
	WaitForChild = function() return roblox.Instance.new("Folder") end,
}
local workspaceStub = roblox.Instance.new("Folder")
local camera = { CFrame = roblox.CFrame.new(0, 10, 0) }
local services = {
	Players = { LocalPlayer = player },
	ReplicatedStorage = { WaitForChild = function() return "LoaderPlan" end },
	RunService = { Heartbeat = { Connect = function(_, f) beat = f end } },
}
local folder, button
local Instance = {
	new = function(class)
		if class == "TextButton" then -- Activated cannot be fired from outside Roblox
			button = { Activated = { Connect = function(_, f) press = f end } }
			return button
		end
		local made = roblox.Instance.new(class)
		if class == "Folder" then
			folder = made
		end
		return made
	end,
}
local env = {
	game = { GetService = function(_, name) return services[name] end },
	workspace = setmetatable({ CurrentCamera = camera }, { __index = workspaceStub }),
	Instance = Instance,
	require = function() return Plan end,
}
for _, name in { "Vector2", "Vector3", "CFrame", "Color3", "UDim2", "Enum" } do
	env[name] = (roblox :: any)[name]
end
-- the script parents its folder to workspace and its button to the screen: stand-ins take plain tables
local source = fs.readFile(process.cwd .. "code/Loader.client.luau")
source = source:gsub("folder%.Name, folder%.Parent = \"Loaded\", workspace", "folder.Name = \"Loaded\"")
source = source:gsub("button%.Parent, gui%.Parent = gui, [^\n]+", "")
luau.load(source, { environment = env, injectGlobals = true })()

local function run(frames)
	for _ = 1, frames do
		beat(1 / 60)
	end
end
local function parts()
	local n = 0
	for _, d in folder:GetDescendants() do
		if d:IsA("Part") then
			n += 1
		end
	end
	return n
end

run(1)
check("one change a frame", #folder:GetChildren() == 1)
run(1000)
local normal = parts()
check("it loads, within the budget", normal > 100 and normal <= 1500)
press()
run(1000)
check("simple graphics shows less", parts() > 0 and parts() <= 500)
press()
run(1000)
check("and back again", parts() == normal)
camera.CFrame = roblox.CFrame.new(100000, 10, 0)
run(2000)
check("walking away lets everything go", parts() == 0)

print(`{count - failed}/{count} passed; {normal} parts in normal mode`)
process.exit(if failed == 0 then 0 else 1)
