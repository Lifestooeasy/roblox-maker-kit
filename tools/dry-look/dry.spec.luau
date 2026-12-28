-- lune run dry.spec     (from this folder)
local T = require("../../code/tests/harness")
local Stage = require("./stage")
local page = require("./page")
local layout = require("./layout")
local rbx = require("@lune/roblox")
local process = require("@lune/process")

local FILE = "example/scenes.luau"
local function find(items: { any }, ending: string): any
	for _, it in items do
		if string.sub(it.path, -#ending) == ending then
			return it
		end
	end
	return nil
end
local function make(class: string, props: any, parent: any): any
	local o: any = rbx.Instance.new(class)
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local Enum, U, V = rbx.Enum, rbx.UDim2, rbx.Vector2
local function lay(build: (any) -> ()): { any }
	local gui = make("ScreenGui", { Name = "G" }, make("Folder", {}, nil))
	build(gui)
	return layout({ gui }, { w = 400, h = 300, safe = { left = 40, top = 0, right = 0, bottom = 0 } })
end

T.it("place, size, anchor and the safe area", function()
	local it = lay(function(g)
		make("Frame", { Name = "A", Size = U.fromScale(0.5, 0.5), Position = U.fromScale(0.5, 0.5), AnchorPoint = V.new(0.5, 0.5) }, g)
	end)[1]
	T.eq(it.x, 40 + 90)
	T.eq(it.y, 75)
	T.eq(it.w, 180)
end)
T.it("a list, a padding and a UIScale", function()
	local items = lay(function(g)
		local row = make("Frame", { Name = "Row", Size = U.fromOffset(100, 50) }, g)
		make("UIScale", { Scale = 2 }, row)
		make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = rbx.UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, row)
		make("Frame", { Name = "B", Size = U.fromOffset(20, 20), LayoutOrder = 2 }, row)
		make("Frame", { Name = "A", Size = U.fromOffset(10, 10), LayoutOrder = 1 }, row)
	end)
	T.eq(find(items, "Row").w, 200)
	T.eq(find(items, "A").x, 40)
	T.eq(find(items, "B").x, 40 + 20 + 10)
end)
T.it("the kit's screens come out on every device, without errors", function()
	for name in Stage.devices do
		for _, scene in { "start", "shop", "pressed" } do
			local play = Stage.open(FILE, scene, name)
			play.step(1)
			T.eq(play.errors[1], nil)
			T.ok(find(play.items(), "Body.Shop"), name .. " " .. scene)
		end
	end
end)
T.it("the popup is there after the tap, and tweens move step by step", function()
	local play = Stage.open(FILE, "start", "phone")
	T.eq(find(play.items(), "View.Popup"), nil)
	local gui = play.world.player.PlayerGui
	local face = gui.Main.View.Body.Shop.Face
	play.world.press(gui.Main.View.Body.Shop)
	T.ok(find(play.items(), "View.Popup"))
	local world = play.world
	world.spawn("client", function()
		world.globals.game:GetService("TweenService"):Create(face, { Time = 1, RepeatCount = 0 }, { Rotation = 90 }):Play()
	end)
	play.step(0.5)
	T.ok(face.Rotation > 10 and face.Rotation < 89, `halfway, it is at {face.Rotation}`)
	play.step(1)
	T.eq(face.Rotation, 90)
end)
T.it("the page holds the letters, and a text cannot end the script", function()
	local html = page("x", Stage.device("phone"), { { { text = "</script>" } } }, {})
	T.ok(string.find(html, "<\\/script>", 1, true))
end)
T.it("an unknown device is refused", function()
	T.breaks(function()
		Stage.device("fridge")
	end)
end)

process.exit(if T.finish() > 0 then 1 else 0)
