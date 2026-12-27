--!strict
-- Counter.luau: a coin and a large number that jumps a little when it grows.
--   local coins = kit:counter({ value = 0 })        coins.root        coins.set(1234)   shows 1,234
local Make = require("./Make")
local Letters = require("./Letters")
local make = Make.make

return function(kit: any, o: { [string]: any }): any
	local t = kit.theme
	local coin = make("Frame", { Name = "Coin", Size = UDim2.fromOffset(26, 26) })
	Make.fade(coin, t.hue.gold)
	Make.corner(coin, 0.5)
	make("UIStroke", { Color = t.ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = coin })
	local ring = make("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6), Parent = coin })
	Make.corner(ring, 0.5)
	make("UIStroke", { Color = t.hue.gold.bottom, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = ring })
	local label = kit:text("number", "", { Name = "Value", color = t.hue.gold.top })
	local grow = make("UIScale", { Parent = label })
	local root = Make.row({ Name = o.name or "Counter", gap = 8, AutomaticSize = Enum.AutomaticSize.XY, Parent = o.parent, coin, label })
	local counter: any = { root = root, label = label }
	function counter.set(value: number)
		local more = counter.value ~= nil and value > counter.value
		counter.value, label.Text = value, Letters.short(value)
		if more then
			grow.Scale = 1.15
			Make.tween(grow, t.time.bump, { Scale = 1 })
		end
	end
	counter.set(o.value or 0)
	return counter
end
