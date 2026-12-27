-- roblox.luau: a small stand-in for Roblox, so that a game runs in a terminal, without Studio, in no time.
-- Lune brings the objects themselves (Instance, UDim2, Color3 ...) and refuses a property that does not exist. This file adds what moves: signals, remotes,
-- players, waiting, tweens, a data store. Time is made up: world.step(60) is a minute, and takes a moment.
--
--   local world = Roblox.open("build/place.rbxl")    a place made by `rojo build`; or Roblox.new() for an empty one
--   world.start()                                     the server scripts run
--   local player = world.join("Ana", 1)               somebody comes, their local scripts run
--   world.press(button); world.step(1)                a tap, and a second goes by
--   world.leave(player); world.close()                they leave; the server stops
--   world.errors                                      what went wrong in any thread, as text
--   world.modules("ui-kit/src")                       a folder of .luau files as ModuleScripts, for world.require(module)
--
-- WHAT IT DOES NOT DO: it draws nothing, lays nothing out, has no physics, and does not hide from the device what only the server may see
-- (nor LocalPlayer from the server). Only a ScreenGui has an AbsoluteSize: world.screen. One player at a time.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rbx = require("@lune/roblox")
local serde = require("@lune/serde")

local Roblox = {}
local world: any = nil -- the one that runs now

-- SIGNALS ------------------------------------------------------------------------------------------------------------------------------
local function signal(): any
	local list, s = {}, {}
	function s.Connect(_, fn)
		local link = { Connected = true, side = world.side, fn = fn }
		function link.Disconnect()
			link.Connected = false
			local at = table.find(list, link)
			if at then
				table.remove(list, at)
			end
		end
		table.insert(list, link)
		return link
	end
	function s.Once(_, fn)
		local link
		link = s:Connect(function(...)
			link:Disconnect()
			fn(...)
		end)
		return link
	end
	function s.Wait()
		local thread = coroutine.running()
		s:Once(function(...)
			world.resume(thread, ...)
		end)
		return coroutine.yield()
	end
	function s.fire(...)
		for _, link in table.clone(list) do
			if link.Connected then
				world.spawn(link.side, link.fn, ...)
			end
		end
	end
	return s
end
-- the signal of an object, by its name; made when somebody first asks for it
local function signalOf(object: any, name: string): any
	local mine = world.signals[object] or {}
	world.signals[object] = mine
	mine[name] = mine[name] or signal()
	return mine[name]
end

-- WHAT LUNE'S OBJECTS DO NOT HAVE --------------------------------------------------------------------------------------------------------
local EVENTS = {
	Instance = { "ChildAdded", "ChildRemoved", "Destroying" },
	GuiButton = { "Activated", "MouseButton1Down", "MouseButton1Up", "MouseButton1Click" },
	GuiObject = { "MouseEnter", "MouseLeave" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" },
	Players = { "PlayerAdded", "PlayerRemoving" },
	RunService = { "Heartbeat", "RenderStepped" },
}
for class, names in EVENTS do
	for _, name in names do
		rbx.implementProperty(class, name, function(object)
			return signalOf(object, name)
		end)
	end
end

local function method(class: string, name: string, fn: (...any) -> ...any)
	rbx.implementMethod(class, name, fn)
end
local function watch(object: any, key: string, read: () -> any): any
	local name = "~" .. key
	local mine = world.signals[object]
	if not (mine and mine[name]) then
		table.insert(world.watched, { read = read, last = read(), signal = signalOf(object, name) })
	end
	return signalOf(object, name)
end
method("Instance", "GetPropertyChangedSignal", function(object, key)
	return watch(object, key, function()
		return object[key]
	end)
end)
method("Instance", "GetAttributeChangedSignal", function(object, key)
	return watch(object, "@" .. key, function()
		return object:GetAttribute(key)
	end)
end)
method("Instance", "WaitForChild", function(object, name, seconds)
	local from = world.clock
	while true do
		local child = object:FindFirstChild(name)
		if child or (seconds and world.clock - from >= seconds) then
			return child
		elseif world.clock - from > 5 then
			error(`infinite yield possible on {object.Name}:WaitForChild("{name}")`, 0)
		end
		world.globals.task.wait()
	end
end)

method("Players", "GetPlayers", function()
	return if world.player then { world.player } else {}
end)
method("Players", "GetPlayerByUserId", function(_, id)
	return if world.player and world.player.UserId == id then world.player else nil
end)
method("RemoteEvent", "FireServer", function(remote, ...)
	assert(world.side == "client", "FireServer can only be called by a local script")
	signalOf(remote, "OnServerEvent").fire(world.player, ...)
end)
method("RemoteEvent", "FireClient", function(remote, _player, ...)
	assert(world.side == "server", "FireClient can only be called by the server")
	signalOf(remote, "OnClientEvent").fire(...)
end)
method("RemoteEvent", "FireAllClients", function(remote, ...)
	signalOf(remote, "OnClientEvent").fire(...)
end)
method("RunService", "IsServer", function()
	return world.side == "server"
end)
method("RunService", "IsClient", function()
	return world.side == "client"
end)
method("RunService", "IsStudio", function()
	return world.studio
end)
method("DataModel", "BindToClose", function(_, fn)
	table.insert(world.closing, fn)
end)
method("TweenService", "Create", function(_, object, info, goal)
	for key in goal do
		local _ = object[key] -- a misspelled goal is an error here, not later
	end
	local tween = { Completed = signal() }
	function tween.Play()
		world.globals.task.delay(if info.RepeatCount == -1 then math.huge else info.Time, function()
			pcall(function() -- it may have been destroyed by now, which Roblox does not mind
				for key, value in goal do
					object[key] = value
				end
			end)
			tween.Completed.fire()
		end)
	end
	function tween.Cancel() end
	return tween
end)

-- A data store that keeps what JSON can keep, as the real one does. world.down = true: Roblox has an outage.
method("DataStoreService", "GetDataStore", function(_, name)
	local kept = world.stores[name] or {}
	world.stores[name] = kept
	local function ask()
		world.globals.task.wait(0.1)
		if world.down then
			error("502: the data store does not answer", 0)
		end
	end
	local store = {}
	function store.GetAsync(_, key)
		ask()
		return if kept[key] then serde.decode("json", kept[key]) else nil
	end
	function store.UpdateAsync(_, key, change)
		ask()
		local new = change(if kept[key] then serde.decode("json", kept[key]) else nil)
		if new ~= nil then
			kept[key] = serde.encode("json", new)
		end
		return new
	end
	return store
end)

-- The live values of the Creator Hub: world.configs["coins.press"] = 5
method("ConfigService", "GetConfigAsync", function()
	world.globals.task.wait(0.1)
	local down = world.down
	return {
		Error = rbx.Enum.ConfigSnapshotErrorState[if down then "LoadFailed" else "None"], Outdated = true,
		Refresh = function() end,
		GetValue = function(_, key)
			return world.configs[key]
		end,
	}
end)

-- Meshes made in code: only what is needed to count and measure them. world.meshes = false: this device gives none.
-- world.openMeshes, world.mostMeshes: how many can still change, now and at worst.
method("AssetService", "CreateEditableMesh", function()
	if not world.meshes then
		return nil
	end
	local mesh = { points = {}, triangles = {} }
	world.openMeshes += 1
	world.mostMeshes = math.max(world.mostMeshes, world.openMeshes)
	function mesh.AddVertex(_, p)
		table.insert(mesh.points, p)
		return #mesh.points
	end
	function mesh.AddTriangle(_, a, b, c)
		table.insert(mesh.triangles, { a, b, c })
		return #mesh.triangles
	end
	function mesh.AddNormal()
		return 1
	end
	function mesh.AddColor()
		return 1
	end
	function mesh.SetFaceNormals() end
	function mesh.SetFaceColors() end
	function mesh.Destroy()
		world.openMeshes -= 1
	end
	return mesh
end)
method("AssetService", "CreateEditableMeshAsync", function(_, content)
	return content.object
end)
method("AssetService", "CreateDataModelContentAsync", function(_, content)
	world.globals.task.wait(0.05)
	return rbx.Enum.CreateContentResult.Success, content
end)
method("AssetService", "CreateMeshPartAsync", function(_, content)
	local part, lo, hi = rbx.Instance.new("MeshPart"), rbx.Vector3.one * math.huge, rbx.Vector3.one * -math.huge
	for _, p in content.object.points do
		lo, hi = lo:Min(p), hi:Max(p)
	end
	part.Size = hi - lo
	world.triangles[part] = #content.object.triangles
	return part
end)

-- Random numbers that can be repeated. Others than those of Roblox for the same seed.
local Random = {}
function Random.new(seed: number?)
	local state = (seed or os.clock() * 1e6) % 4294967296 // 1
	local r = {}
	function r.NextNumber(_, lo, hi)
		state = (state + 0x6D2B79F5) % 4294967296
		local t = bit32.bxor(state, bit32.rshift(state, 15))
		t = bit32.bxor((t % 65536 * 40503 + t // 65536 * 60493) % 4294967296, bit32.rshift(t, 13))
		local x = t / 4294967296
		return if lo then lo + (hi - lo) * x else x
	end
	function r.NextInteger(_, lo, hi)
		return math.floor(r:NextNumber(lo, hi + 1))
	end
	return r
end

-- A WORLD ------------------------------------------------------------------------------------------------------------------------------
function Roblox.new(game: any?): any
	local w: any = {
		game = game or rbx.Instance.new("DataModel"),
		clock = 0, side = "server", player = nil, studio = true, down = false, meshes = true,
		screen = rbx.Vector2.new(844, 390), -- a phone on its side
		errors = {}, signals = {}, watched = {}, closing = {}, stores = {}, configs = {}, openMeshes = 0, mostMeshes = 0, triangles = {}, guis = {}, line = {}, sides = {}, loaded = { server = {}, client = {} },
	}
	world = w

	-- THREADS: whoever waits stands in a line by the clock
	function w.resume(thread, ...)
		local before = w.side
		w.side = w.sides[thread] or before
		local ok, why = coroutine.resume(thread, ...)
		if not ok then
			table.insert(w.errors, `{why}\n{debug.traceback(thread)}`)
		end
		w.side = before
	end
	function w.spawn(side, fn, ...)
		local thread = if type(fn) == "thread" then fn else coroutine.create(fn)
		w.sides[thread] = side
		w.resume(thread, ...)
		return thread
	end
	local count = 0
	local function later(seconds, thread, ...)
		count += 1
		table.insert(w.line, { at = w.clock + math.max(seconds or 0, 1 / 60), n = count, thread = thread, with = table.pack(...) })
	end
	local task = {}
	function task.spawn(fn, ...)
		return w.spawn(w.side, fn, ...)
	end
	function task.delay(seconds, fn, ...)
		local thread = coroutine.create(fn)
		w.sides[thread] = w.side
		later(seconds, thread, ...)
		return thread
	end
	function task.defer(fn, ...)
		return task.delay(0, fn, ...)
	end
	function task.wait(seconds)
		local from = w.clock
		later(seconds, coroutine.running())
		coroutine.yield()
		return w.clock - from
	end
	function task.cancel(thread)
		for i = #w.line, 1, -1 do
			if w.line[i].thread == thread then
				table.remove(w.line, i)
			end
		end
	end

	local function look()
		for _, gui in w.guis do
			pcall(function() -- a destroyed object can no longer be asked, here and below
				if gui.AbsoluteSize ~= w.screen then -- world.screen was changed: a turned phone
					gui.AbsoluteSize = w.screen
				end
			end)
		end
		for _, one in w.watched do
			local there, is = pcall(one.read)
			if there and is ~= one.last then
				one.last = is
				one.signal.fire()
			end
		end
	end
	-- So many seconds go by.
	function w.step(seconds)
		local till = w.clock + (seconds or 1 / 60)
		look()
		while true do
			local first
			for i, one in w.line do
				if one.at <= till and (not first or one.at < w.line[first].at or (one.at == w.line[first].at and one.n < w.line[first].n)) then
					first = i
				end
			end
			if not first then
				break
			end
			local one = table.remove(w.line, first)
			w.clock = math.max(w.clock, one.at)
			w.resume(one.thread, table.unpack(one.with, 1, one.with.n))
			look()
		end
		w.clock = till
	end

	-- SCRIPTS
	w.globals = {
		game = w.game, workspace = w.game:GetService("Workspace"), task = task, Random = Random, Enum = rbx.Enum,
		Content = { fromObject = function(object)
			return { object = object }
		end },
		TweenInfo = { new = function(seconds, style, direction, loops)
			return { Time = seconds or 1, EasingStyle = style, EasingDirection = direction, RepeatCount = loops or 0 }
		end },
		os = setmetatable({ clock = function()
			return w.clock
		end, time = function()
			return 1_700_000_000 + math.floor(w.clock)
		end }, { __index = os }),
	}
	for _, name in { "Vector2", "Vector3", "CFrame", "Color3", "UDim", "UDim2", "Rect", "Font", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange" } do
		w.globals[name] = rbx[name]
	end
	-- Lune knows these properties and has no value for them, so they are written onto the objects
	w.globals.Instance = { new = function(class)
		local object = rbx.Instance.new(class)
		if object:IsA("LayerCollector") then
			object.AbsoluteSize, object.AbsolutePosition = w.screen, rbx.Vector2.zero
			table.insert(w.guis, object)
		end
		return object
	end }
	w.game:GetService("GuiService").TopbarInset = rbx.Rect.new(0, 0, 0, 0)

	-- "./Name", "../Folder/Name", "@self/Name", "@game/Service/Name": as Roblox reads them
	local function find(from, path)
		local at = from.Parent
		for i, step in string.split(path, "/") do
			if step == "@self" then
				at = from
			elseif step == "@game" then
				at = w.game
			elseif step == ".." then
				at = at.Parent
			elseif step ~= "." then
				at = if at == w.game then w.game:GetService(step) else at:FindFirstChild(step)
			end
			if not at then
				error(`{from:GetFullName()}: there is no "{path}" (part {i})`, 0)
			end
		end
		return at
	end
	local function run(source, side)
		local env = table.clone(w.globals)
		env.script = source
		env.require = function(what)
			return w.require(if type(what) == "string" then find(source, what) else what, side)
		end
		return luau.load(source.Source, { debugName = source:GetFullName(), environment = env })()
	end
	-- What a ModuleScript returns; each side has its own, as in Roblox.
	function w.require(module, side)
		local mine = w.loaded[side or w.side]
		if not mine[module] then
			mine[module] = { run(module, side or w.side) }
		end
		return mine[module][1]
	end
	function w.modules(folder)
		local into = rbx.Instance.new("Folder")
		into.Name = string.match(folder, "([^/]+)/*$")
		for _, name in fs.readDir(folder) do
			local called = string.match(name, "^([%w_]+)%.luau$")
			if called then
				local module = rbx.Instance.new("ModuleScript")
				module.Name, module.Source, module.Parent = called, fs.readFile(folder .. "/" .. name), into
			end
		end
		into.Parent = w.game:GetService("ReplicatedStorage")
		return into
	end

	-- PEOPLE
	function w.start()
		for _, one in w.game:GetService("ServerScriptService"):GetDescendants() do
			if one.ClassName == "Script" then
				w.spawn("server", run, one, "server")
			end
		end
		w.step()
	end
	function w.join(name, id)
		local player, gui, scripts = rbx.Instance.new("Player"), rbx.Instance.new("PlayerGui"), rbx.Instance.new("PlayerScripts")
		player.Name, player.UserId, player.Parent = name, id, w.game:GetService("Players")
		gui.Name, gui.Parent, scripts.Name, scripts.Parent = "PlayerGui", player, "PlayerScripts", player
		w.player, w.loaded.client = player, {}
		w.game:GetService("Players").LocalPlayer = player
		signalOf(w.game:GetService("Players"), "PlayerAdded").fire(player)
		local from = w.game:GetService("StarterPlayer"):FindFirstChild("StarterPlayerScripts")
		for _, one in if from then from:GetChildren() else {} do
			one:Clone().Parent = scripts
		end
		for _, one in scripts:GetDescendants() do
			if one.ClassName == "LocalScript" then
				w.spawn("client", run, one, "client")
			end
		end
		w.step()
		return player
	end
	function w.leave(player)
		signalOf(w.game:GetService("Players"), "PlayerRemoving").fire(player)
		w.player = nil
		player.Parent = nil
		w.step()
	end
	function w.close()
		if w.player then
			w.leave(w.player)
		end
		for _, fn in w.closing do
			w.spawn("server", fn)
		end
		w.step(30) -- Roblox gives a server no more than this
	end
	function w.press(button)
		assert(button:IsA("GuiButton"), "only a button can be pressed")
		for _, name in { "MouseButton1Down", "MouseButton1Up", "Activated" } do
			signalOf(button, name).fire()
		end
	end
	return w
end

-- A place file made by `rojo build`.
function Roblox.open(file: string): any
	return Roblox.new(rbx.deserializePlace(fs.readFile(file)))
end

return Roblox
