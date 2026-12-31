-- stage.luau: reads a scene file and brings its screen to life in the stand-in world (../../code/tests/roblox.luau), for one device.
--   local play = Stage.open("example/scenes.luau", "shop", "phone")
--   play.items()        the boxes of the screen now (layout.luau)        play.step(0.5)   half a second goes by
--   play.errors         what the scripts of the game reported
-- A scene file returns { modules = { kit = "folder of .luau files" }, script = "a LocalScript file", scenes = { name = function(world, gui) end },
--   order = { names }, pictures = { ["rbxassetid://..."] = "file.png" } }. Instead of modules and script: place = "build/place.rbxl".
-- Paths are read from the folder of the scene file.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local rbx = require("@lune/roblox")
local Roblox = require("../../code/tests/roblox")
local layout = require("./layout")

local Stage = {}

-- safe: what notch and home bar take. bar: where the free part of Roblox's top bar begins (its own buttons stand left of it).
Stage.devices = {
	phone = { w = 844, h = 390, safe = { left = 47, top = 0, right = 47, bottom = 21 }, bar = 110, touch = true },
	smallphone = { w = 667, h = 375, safe = { left = 0, top = 0, right = 0, bottom = 0 }, bar = 110, touch = true },
	upright = { w = 390, h = 844, safe = { left = 0, top = 47, right = 0, bottom = 34 }, bar = 110, touch = true },
	tablet = { w = 1024, h = 768, safe = { left = 0, top = 0, right = 0, bottom = 0 }, bar = 120, touch = true },
	computer = { w = 1366, h = 768, safe = { left = 0, top = 0, right = 0, bottom = 0 }, bar = 120, touch = false },
}

function Stage.device(name: string): any
	local d = Stage.devices[name]
	if d then
		return d
	end
	local w, h = string.match(name, "^(%d+)x(%d+)$")
	assert(w, `no device called "{name}": phone, smallphone, upright, tablet, computer, or WIDTHxHEIGHT`)
	return { w = tonumber(w), h = tonumber(h), safe = { left = 0, top = 0, right = 0, bottom = 0 }, bar = 120, touch = false }
end

local function join(folder: string, path: string): string
	return if string.sub(path, 1, 1) == "/" then path else folder .. path
end

-- Tweens that move: the stand-in sets the goal only at the end. The game is given a `game` whose TweenService goes there step by step.
local function smooth(world: any)
	local real = world.game
	local function mix(a: any, b: any, t: number): any
		if type(a) == "number" then
			return a + (b - a) * t
		end
		local ok, value = pcall(function()
			return a:Lerp(b, t)
		end)
		return if ok then value else nil
	end
	local tweens = {}
	function tweens.Create(_, object, info, goal)
		for key in goal do
			local _ = object[key]
		end
		local done = { list = {} }
		local tween = { Completed = { Connect = function(_, fn)
			table.insert(done.list, fn)
		end, Once = function(_, fn)
			table.insert(done.list, fn)
		end, Wait = function()
			world.globals.task.wait(info.Time)
		end } }
		local stopped = false
		function tween.Play()
			local from = {}
			for key in goal do
				from[key] = object[key]
			end
			world.globals.task.spawn(function()
				local start = world.clock
				while not stopped do
					local t = math.min(1, (world.clock - start) / math.max(info.Time, 1e-3))
					local eased = 1 - (1 - t) * (1 - t)
					pcall(function()
						for key, value in goal do
							local between = mix(from[key], value, eased)
							object[key] = if t >= 1 or between == nil then value else between
						end
					end)
					if t >= 1 then
						if info.RepeatCount ~= -1 then
							break
						end
						start = world.clock
					end
					world.globals.task.wait(1 / 30)
				end
				for _, fn in done.list do
					fn()
				end
			end)
		end
		function tween.Cancel()
			stopped = true
		end
		return tween
	end
	world.globals.game = setmetatable({
		GetService = function(_, name)
			return if name == "TweenService" then tweens else real:GetService(name)
		end,
	}, { __index = function(_, key)
		return real[key]
	end })
end

function Stage.load(file: string): (any, string)
	local folder = string.match(file, "^(.*/)") or "./"
	-- the file can use UDim2, Color3 and the rest, as a script in the game does
	local env = {}
	for _, name in { "Enum", "Vector2", "Vector3", "UDim", "UDim2", "Color3", "CFrame", "Rect" } do
		env[name] = (rbx :: any)[name]
	end
	local spec = luau.load(fs.readFile(file), { debugName = file, environment = env })()
	return spec, folder
end

function Stage.names(spec: any): { string }
	if spec.order then
		return spec.order
	end
	local names = {}
	for name in spec.scenes or { start = true } do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

function Stage.open(file: string, scene: string?, deviceName: string?): any
	local spec, folder = Stage.load(file)
	local device = Stage.device(deviceName or "phone")
	local world = if spec.place then Roblox.open(join(folder, spec.place)) else Roblox.new()
	local safe = device.safe
	world.screen = rbx.Vector2.new(device.w - safe.left - safe.right, device.h - safe.top - safe.bottom)
	world.game:GetService("GuiService").TopbarInset = rbx.Rect.new(device.bar, 0, world.screen.X, 58)
	smooth(world)
	for alias, path in spec.modules or {} do
		world.modules((string.gsub(join(folder, path), "/$", ""))).Name = alias
	end
	if spec.script then
		local holder = rbx.Instance.new("Folder")
		holder.Name, holder.Parent = "StarterPlayerScripts", world.game:GetService("StarterPlayer")
		local script = rbx.Instance.new("LocalScript")
		script.Name, script.Source, script.Parent = "Scene", fs.readFile(join(folder, spec.script)), holder
	end
	world.start()
	local player = world.join("Player", 1)
	world.step(1)
	if scene then
		local act = spec.scenes and spec.scenes[scene]
		assert(act or not spec.scenes, `no scene called "{scene}" in {file}`)
		if act then
			act(world, player.PlayerGui)
		end
	end
	local play = { world = world, device = device, errors = world.errors, spec = spec, folder = folder }
	function play.items(): { any }
		local guis = {}
		for _, gui in player.PlayerGui:GetChildren() do
			if gui:IsA("ScreenGui") then
				table.insert(guis, gui)
			end
		end
		local items
		items, play.objects = layout(guis, device) -- objects: what each item was made from
		return items
	end
	function play.step(seconds: number)
		world.step(seconds)
	end
	return play
end

return Stage
