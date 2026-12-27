-- lune run tests/test_ops.luau <dir-with-generated-chunks>
-- Runs the generated execute_luau chunks against FAKE Studio objects (camera, instances, services) so the
-- glue code (path resolution, bbox, camera set + engine-style re-measure, GUI extraction, logs) is exercised
-- without Studio. Real engine behaviour (layout, insets, device emulation) still needs a live Studio run.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local R = require("@lune/roblox")
local V3, V2, CF, Enum, Color3 = R.Vector3, R.Vector2, R.CFrame, R.Enum, R.Color3
local dir = process.args[1]
local fails, passes = 0, 0
local function check(name, cond, detail)
	if cond then passes += 1 else fails += 1; print("FAIL " .. name .. " " .. tostring(detail or "")) end
end

-- fake instance tree ------------------------------------------------------------------------------------
local BASES = {
	TextLabel = { "GuiObject", "GuiBase2d" }, TextButton = { "GuiButton", "GuiObject", "GuiBase2d" },
	ImageLabel = { "GuiObject", "GuiBase2d" }, ImageButton = { "GuiButton", "GuiObject", "GuiBase2d" },
	Frame = { "GuiObject", "GuiBase2d" }, ScrollingFrame = { "GuiObject", "GuiBase2d" },
	ScreenGui = { "LayerCollector", "GuiBase2d" }, PlayerGui = {}, Model = { "PVInstance" }, Part = { "BasePart", "PVInstance" },
	UIStroke = {}, Workspace = {}, Player = {}, Players = {},
}
local Fake = {}
Fake.__index = Fake
local function new(class, props, children)
	local o = setmetatable({ ClassName = class, Name = props.Name or class, _children = {} }, Fake)
	for k, v in props do o[k] = v end
	for _, c in children or {} do c.Parent = o; table.insert(o._children, c) end
	return o
end
function Fake:IsA(c)
	if self.ClassName == c or c == "Instance" then return true end
	for _, b in BASES[self.ClassName] or {} do if b == c then return true end end
	return false
end
function Fake:GetChildren() return table.clone(self._children) end
function Fake:GetDescendants()
	local out = {}
	local function walk(o) for _, c in o._children do table.insert(out, c); walk(c) end end
	walk(self)
	return out
end
function Fake:FindFirstChild(n) for _, c in self._children do if c.Name == n then return c end end return nil end
function Fake:FindFirstChildOfClass(n) for _, c in self._children do if c.ClassName == n then return c end end return nil end
function Fake:FindFirstAncestorWhichIsA(c)
	local p = self.Parent
	while p do if p:IsA(c) then return p end p = p.Parent end
	return nil
end
function Fake:GetFullName()
	local names, p = {}, self
	while p and p.Name ~= "Game" do table.insert(names, 1, p.Name); p = p.Parent end
	return table.concat(names, ".")
end
local function gui(class, x, y, w, h, props, children)
	props = props or {}
	props.AbsolutePosition, props.AbsoluteSize = V2.new(x, y), V2.new(w, h)
	if props.Visible == nil then props.Visible = true end
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.BackgroundColor3 = props.BackgroundColor3 or Color3.new(1, 1, 1)
	props.ClipsDescendants = props.ClipsDescendants or false
	if class:match("^Text") then
		props.TextTransparency = props.TextTransparency or 0
		props.TextStrokeTransparency = props.TextStrokeTransparency or 1
		props.TextStrokeColor3 = props.TextStrokeColor3 or Color3.new(0, 0, 0)
		props.TextColor3 = props.TextColor3 or Color3.new(1, 1, 1)
		props.TextScaled = props.TextScaled or false
		props.TextSize = props.TextSize or 24
		props.TextBounds = props.TextBounds or V2.new(math.min(w, 40), 24)
		if props.TextFits == nil then props.TextFits = true end
	end
	if class:match("^Image") then
		props.ImageTransparency = props.ImageTransparency or 0
		props.Image = props.Image or "rbxassetid://1"
		if props.IsLoaded == nil then props.IsLoaded = true end
	end
	return new(class, props, children)
end

local function makeWorld(screenGuiChildren, ignoreInset, screenInsets)
	local cam = {
		CFrame = CF.new(0, 20, 20), FieldOfView = 70, ViewportSize = V2.new(1280, 720),
		CameraType = Enum.CameraType.Custom, Focus = CF.new(),
	}
	function cam:WorldToViewportPoint(p)
		local o = self.CFrame:PointToObjectSpace(p)
		local z = -o.Z
		local tanV = math.tan(math.rad(self.FieldOfView) / 2)
		local tanH = tanV * self.ViewportSize.X / self.ViewportSize.Y
		if z <= 0 then return V3.new(0, 0, z), false end
		local x = (o.X / (z * tanH) + 1) / 2 * self.ViewportSize.X
		local y = (1 - o.Y / (z * tanV)) / 2 * self.ViewportSize.Y
		return V3.new(x, y, z), true
	end
	local houseCF = CF.new(5, 30, -10) * CF.Angles(0, math.rad(30), 0)
	local house = new("Model", { Name = "House" })
	function house:GetBoundingBox() return houseCF, V3.new(40, 60, 2) end
	local ws = new("Workspace", { Name = "Workspace", CurrentCamera = cam }, { house })
	local sg = gui("ScreenGui", 0, 0, 1280, 684, { Name = "Main", Enabled = true, IgnoreGuiInset = ignoreInset or false,
		ScreenInsets = screenInsets or Enum.ScreenInsets.DeviceSafeInsets }, screenGuiChildren)
	local pg = new("PlayerGui", { Name = "PlayerGui" }, { sg })
	local lp = new("Player", { Name = "Tester" }, { pg })
	local players = new("Players", { Name = "Players", LocalPlayer = lp }, { lp })
	local logs = { { message = "Workspace.Script:3: attempt to index nil", messageType = Enum.MessageType.MessageError, timestamp = 100 },
		{ message = "just info", messageType = Enum.MessageType.MessageOutput, timestamp = 101 } }
	local simCalls = {}
	local services = {
		StudioDeviceSimulatorService = { SetOrientationAsync = function(_, o) table.insert(simCalls, o) end },
		Workspace = ws, Players = players,
		HttpService = { JSONEncode = function(_, v) return serde.encode("json", v) end, JSONDecode = function(_, s) return serde.decode("json", s) end },
		GuiService = { GetGuiInset = function() return V2.new(0, 36), V2.new(0, 0) end },
		LogService = { GetLogHistory = function() return logs end },
		StarterGui = new("Frame", { Name = "StarterGui" }),
	}
	local game = new("DataModel", { Name = "Game" }, { ws, players })
	function game:GetService(n) local s = services[n]; if not s then error("no service " .. n) end return s end
	return game, ws, cam, house, houseCF, simCalls
end

local function run(file, game, ws)
	local env = { game = game, workspace = ws, Vector3 = V3, Vector2 = V2, CFrame = CF, Enum = Enum, Instance = R.Instance,
		task = { wait = function() end }, print = print, warn = print }
	local fn = luau.load(fs.readFile(dir .. "/" .. file), { debugName = file, environment = env })
	return serde.decode("json", fn())
end

-- camera op: target resolved, camera set, engine re-measure agrees with prediction --------------------
for _, case in { { "camera_front.luau", "front" }, { "camera_three.luau", "threequarter" }, { "camera_ortho.luau", "ortho" } } do
	local game, ws, cam = makeWorld({})
	local r = run(case[1], game, ws)
	check(case[2] .. " ok", r.ok, r.err)
	check(case[2] .. " measured inFrame", r.measured and r.measured.inFrame, r.measured and serde.encode("json", r.measured))
	if r.measured and r.predicted and r.measured.bounds then
		local maxd = 0
		for i = 1, 4 do maxd = math.max(maxd, math.abs(r.measured.bounds[i] - r.predicted.bounds[i])) end
		check(case[2] .. " predicted==measured (px)", maxd < 1.0, maxd)
	end
	check(case[2] .. " orig camera returned", r.orig and #r.orig.cf == 12)
	check(case[2] .. " camera moved", (cam.CFrame.Position - V3.new(0, 20, 20)).Magnitude > 1)
	if case[2] == "ortho" then check("ortho fov", cam.FieldOfView == 2, cam.FieldOfView) end
end
-- BROKEN: missing target -> ok=false with a reason, camera untouched
do
	local game, ws, cam = makeWorld({})
	local r = run("camera_missing.luau", game, ws)
	check("missing target fails", r.ok == false and r.err and r.err:find("not found") ~= nil, r.err)
	check("missing target leaves camera", (cam.CFrame.Position - V3.new(0, 20, 20)).Magnitude < 1e-6)
end

-- gui_probe op: clean layout passes; broken layout reports each planted defect ------------------------
local white, black, yellow = Color3.new(1, 1, 1), Color3.new(0, 0, 0), Color3.new(1, 0.85, 0.2)
local function cleanGui()
	return {
		gui("Frame", 340, 100, 600, 400, { Name = "Menu", BackgroundTransparency = 0, BackgroundColor3 = Color3.new(0.1, 0.2, 0.6) }, {
			gui("TextLabel", 360, 120, 560, 60, { Name = "Title", Text = "DEMO GAME", TextColor3 = white }),
			gui("TextButton", 360, 400, 260, 80, { Name = "Play", Text = "PLAY", BackgroundTransparency = 0, BackgroundColor3 = yellow,
				TextColor3 = white }, { new("UIStroke", { Enabled = true, Transparency = 0, Thickness = 3, Color = black,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }) }),
			gui("ImageLabel", 600, 200, 80, 80, { Name = "Icon" }),
		}),
	}
end
local function brokenGui()
	return {
		gui("TextButton", 1250, 10, 80, 80, { Name = "OffEdge", Text = "X" }),
		gui("TextButton", 100, 300, 120, 60, { Name = "A", Text = "A" }),
		gui("TextButton", 150, 320, 120, 60, { Name = "B", Text = "B" }),
		gui("TextLabel", 500, 300, 80, 20, { Name = "Long", Text = "COLLECT YOUR REWARDS NOW", TextFits = false }),
		gui("TextLabel", 500, 350, 200, 30, { Name = "Faint", Text = "score", TextColor3 = Color3.new(1, 1, 0.8),
			BackgroundTransparency = 0, BackgroundColor3 = yellow }),
		gui("ImageLabel", 800, 300, 60, 60, { Name = "NoImg", Image = "" }),
		gui("TextButton", 900, 300, 100, 60, { Name = "Hidden", Text = "h", Visible = false }, {
			gui("TextButton", 2000, 300, 10, 10, { Name = "HiddenChild", Text = "hc" }) }),
	}
end
do
	local game, ws = makeWorld(cleanGui())
	local r = run("probe_touch.luau", game, ws)
	-- the planted console error must be reported and fail the probe even when the layout is clean
	check("clean layout has no layout issues", r.issueCount == 0, serde.encode("json", r.issues))
	check("console error reported", r.consoleErrors and #r.consoleErrors == 1, r.consoleErrors and #r.consoleErrors)
	check("console error fails probe", r.ok == false)
	check("inset applied (title y = 120+36)", r.crop and r.crop[2] == 156, r.crop and serde.encode("json", r.crop))
	check("viewport", r.viewport[1] == 1280 and r.viewport[2] == 720)
end
do
	local game, ws = makeWorld(cleanGui(), true)
	local r = run("probe_nologs.luau", game, ws)
	check("clean + logs off -> ok", r.ok == true, serde.encode("json", r.counts))
	check("IgnoreGuiInset -> no offset", r.crop and r.crop[2] == 120, r.crop and r.crop[2])
end
do
	local game, ws = makeWorld(brokenGui())
	local r = run("probe_nologs.luau", game, ws)
	check("broken layout not ok", r.ok == false)
	for _, k in { "off_edge", "overlap_buttons", "text_truncated", "low_contrast", "missing_image" } do
		check("probe detects " .. k, (r.counts[k] or 0) >= 1, serde.encode("json", r.counts))
	end
	local hiddenFlagged = false
	for _, i in r.issues do if i.path:find("Hidden") then hiddenFlagged = true end end
	check("invisible subtree ignored", not hiddenFlagged)
end
-- ScreenInsets.None: a full-bleed backdrop (as big as its ScreenGui, starting above the screen) is not off_edge ...
local function backdropWorld(sgInsets, extra)
	local kids = { gui("Frame", 0, -72, 1280, 684, { Name = "Backdrop", BackgroundTransparency = 0 }) }
	for _, k in extra or {} do table.insert(kids, k) end
	return makeWorld(kids, false, sgInsets)
end
do
	local game, ws = backdropWorld(Enum.ScreenInsets.None)
	local r = run("probe_nologs.luau", game, ws)
	check("None-mode backdrop not off_edge", (r.counts.off_edge or 0) == 0 and (r.counts.offscreen or 0) == 0, serde.encode("json", r.counts))
	check("None-mode backdrop probe ok", r.ok == true)
end
-- ... legacy IgnoreGuiInset = true behaves the same
do
	local kids = { gui("Frame", 0, -72, 1280, 684, { Name = "Backdrop", BackgroundTransparency = 0 }) }
	local game, ws = makeWorld(kids, true)
	local r = run("probe_nologs.luau", game, ws)
	check("IgnoreGuiInset backdrop not off_edge", (r.counts.off_edge or 0) == 0, serde.encode("json", r.counts))
end
-- BROKEN inputs: a frame that is NOT a backdrop still reports off_edge under a None gui; the default inset mode
-- still reports a real overshoot; an interactive full-size button is never exempt.
do
	local game, ws = backdropWorld(Enum.ScreenInsets.None, { gui("Frame", 1200, 100, 300, 100, { Name = "Stray", BackgroundTransparency = 0 }),
		gui("TextButton", 0, -200, 1280, 684, { Name = "BigButton", Text = "x" }) })
	local r = run("probe_nologs.luau", game, ws)
	check("None-mode stray still off_edge", (r.counts.off_edge or 0) == 2, serde.encode("json", r.counts))
end
do
	local game, ws = makeWorld({ gui("Frame", 0, -300, 1280, 684, { Name = "Pushed", BackgroundTransparency = 0 }) }, false, Enum.ScreenInsets.CoreUISafeInsets)
	local r = run("probe_nologs.luau", game, ws)
	check("default-mode overshoot still off_edge", (r.counts.off_edge or 0) == 1, serde.encode("json", r.counts))
end
-- set_orientation op: calls the simulator with the right enum
do
	local game, ws, _, _, _, simCalls = makeWorld({})
	local r = run("set_orientation.luau", game, ws)
	check("set_orientation ok", r.ok == true and r.viewport[1] == 1280, serde.encode("json", r))
	check("set_orientation called with Portrait", #simCalls == 1 and simCalls[1] == Enum.ScreenOrientation.Portrait, #simCalls)
end
print(("ops tests: %d passed, %d failed"):format(passes, fails))
if fails > 0 then error("ops tests failed") end
