--!strict
-- Tile.luau: a square button for the edge of the screen: a picture and one word over its foot, and a red badge when there is something to do.
--   local shop = kit:tile({ word = "Shop", sign = "🛒", hue = "gold", size = 64, onTap = function() end })
--   shop.badge(3)     a number; true: a dot; false: none
-- picture = any GuiObject (an ImageLabel, a ViewportFrame) stands there instead of the sign.
local Make = require("./Make")
local Letters = require("./Letters")
local Button = require("./Button")
local make = Make.make

return function(kit: any, o: { [string]: any }): any
	local t, size = kit.theme, o.size or 64
	local tile = Button(kit, { name = o.word, hue = o.hue, size = UDim2.fromOffset(size, size), onTap = o.onTap, parent = o.parent })
	local picture = o.picture or make("TextLabel", { Text = o.sign or "", TextSize = math.floor(size * 0.5), FontFace = t.role.button.font, TextColor3 = Color3.new(1, 1, 1) })
	picture.Name, picture.AnchorPoint, picture.Position, picture.Size = "Picture", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.4), UDim2.fromScale(0.7, 0.7)
	picture.Parent = tile.face
	tile.label.Text = o.word
	tile.label.TextSize = Letters.fit(o.word, size, math.max(15, size * 0.26))
	tile.label.Position, tile.label.ZIndex = UDim2.fromScale(0.5, 0.86), 3

	local dot = make("Frame", { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 0, BackgroundColor3 = t.hue.danger.bottom, Visible = false, ZIndex = 5, Parent = tile.root })
	Make.corner(dot, 0.5)
	make("UIStroke", { Color = t.ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = dot })
	local count = make("TextLabel", { Name = "Count", Size = UDim2.fromScale(1, 1), FontFace = t.role.button.font, TextSize = 12, TextColor3 = Color3.new(1, 1, 1), Text = "", Parent = dot })
	function tile.badge(value: number | boolean)
		dot.Visible = value ~= false and value ~= 0
		count.Text = if type(value) ~= "number" then "" elseif value > 9 then "9+" else tostring(value)
	end
	return tile
end
