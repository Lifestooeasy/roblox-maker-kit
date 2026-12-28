-- lune run faults.spec     (from this folder). Every check is given one screen that is broken in exactly that way.
local T = require("../../code/tests/harness")
local Stage = require("../dry-look/stage")
local layout = require("../dry-look/layout")
local faults = require("./faults")
local rbx = require("@lune/roblox")
local process = require("@lune/process")
local U = rbx.UDim2

local function make(class: string, props: any, parent: any): any
	local o: any = rbx.Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local device = { w = 844, h = 390, safe = { left = 0, top = 0, right = 0, bottom = 0 }, bar = 110, touch = true }
local function frame(name, x, y, w, h, parent, more: any?): any
	local props: any = { Name = name, Position = U.fromOffset(x, y), Size = U.fromOffset(w, h) }
	for k, v in more or {} do
		props[k] = v
	end
	return make("Frame", props, parent)
end
local function words(name, text, x, y, w, h, parent): any
	return make("TextLabel", { Name = name, Text = text, TextSize = 20, BackgroundTransparency = 1, Position = U.fromOffset(x, y), Size = U.fromOffset(w, h) }, parent)
end
local function button(name, x, y, w, h, parent): any
	return make("TextButton", { Name = name, Text = "", Position = U.fromOffset(x, y), Size = U.fromOffset(w, h) }, parent)
end
local function kinds(build: (any) -> ()): string
	local gui = make("ScreenGui", { Name = "G" }, make("Folder", {}, nil))
	build(gui)
	local out, had = {}, {}
	for _, f in faults(layout({ gui }, device), device) do
		if not had[f.kind] then
			had[f.kind] = true
			table.insert(out, f.kind)
		end
	end
	table.sort(out)
	return table.concat(out, ",")
end

T.it("a screen with nothing wrong", function()
	T.eq(kinds(function(g)
		local panel = frame("Panel", 200, 100, 300, 200, g)
		words("A", "Shop", 20, 20, 100, 30, panel)
		button("B", 20, 80, 100, 50, panel)
		button("C", 140, 80, 100, 50, panel)
	end), "")
end)
T.it("something lies over letters", function()
	T.eq(kinds(function(g)
		words("A", "Coins", 300, 100, 100, 30, g)
		frame("Bar", 320, 100, 100, 30, g)
	end), "over")
end)
T.it("letters on letters", function()
	T.eq(kinds(function(g)
		words("A", "Coins", 300, 100, 100, 30, g)
		words("B", "Gems", 320, 105, 100, 30, g)
	end), "letters")
end)
T.it("letters stick out of their panel", function()
	T.eq(kinds(function(g)
		local panel = frame("Panel", 300, 100, 80, 60, g)
		words("A", "A very long name", 0, 10, 80, 30, panel)
	end), "edge")
end)
T.it("letters cross the edge of a bar", function()
	T.eq(kinds(function(g)
		frame("Bar", 370, 90, 100, 60, g)
		words("A", "Level 12 of 40", 260, 100, 160, 30, g)
	end), "edge")
end)
T.it("letters cut off by a box that cuts", function()
	T.eq(kinds(function(g)
		local window = frame("Window", 300, 100, 60, 60, g, { ClipsDescendants = true, BackgroundTransparency = 1 })
		words("A", "Leaderboard", 0, 10, 140, 30, window)
	end), "cut")
end)
T.it("a touch area too small", function()
	T.eq(kinds(function(g)
		button("B", 300, 100, 40, 40, g)
	end), "small")
end)
T.it("buttons too close", function()
	T.eq(kinds(function(g)
		button("B", 300, 100, 60, 60, g)
		button("C", 364, 100, 60, 60, g)
	end), "close")
end)
T.it("a button under Roblox's own", function()
	T.eq(kinds(function(g)
		button("B", 20, 10, 60, 60, g)
	end), "roblox")
end)
T.it("what a pop-up covers is not counted", function()
	T.eq(kinds(function(g)
		button("Tiny", 300, 100, 20, 20, g)
		button("Scrim", 0, 0, 844, 390, g)
	end), "")
end)
T.it("the kit's own screens have none", function()
	for _, scene in { "start", "shop" } do
		for _, size in { "phone", "smallphone", "computer" } do
			local play = Stage.open("../dry-look/example/scenes.luau", scene, size)
			play.step(1)
			local f = faults(play.items(), play.device)[1]
			T.ok(not f, f and `{scene} {size}: {f.path}: {f.text}`)
		end
	end
end)

process.exit(if T.finish() > 0 then 1 else 0)
