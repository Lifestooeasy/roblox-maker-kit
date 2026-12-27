--!strict
-- Button.luau: a face with a soft gradient, a darker lip along its foot, one dark outline, a small shine. While it is pressed the face sinks onto the lip.
--   local b = kit:button({ text = "Play", hue = "good", size = UDim2.fromOffset(160, 56), onTap = function() end })
--   b.root     the TextButton          b.face     pictures go in here: they sink along with it
--   b.set({ text = "Wait", enabled = false, hue = "gold" })
local Make = require("./Make")
local Letters = require("./Letters")
local make = Make.make
local LIP = 0.09 -- of the height

return function(kit: any, o: { [string]: any }): any
	local t = kit.theme
	local root = make("TextButton", { Name = o.name or o.text or "Button", Text = "", AutoButtonColor = false, Size = o.size or UDim2.fromOffset(150, 52), Parent = o.parent })
	make("UISizeConstraint", { MinSize = Vector2.one * t.touch, Parent = root })
	local round = t.round.button
	local lip = make("Frame", { Name = "Lip", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, Parent = root })
	Make.corner(lip, round)
	make("UIStroke", { Color = t.ink, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = lip })
	local face = make("Frame", { Name = "Face", Size = UDim2.fromScale(1, 1 - LIP), Parent = root })
	Make.corner(face, round)
	local fade = Make.fade(face, t.hue.main)
	local shine = make("Frame", { Name = "Shine", Position = UDim2.new(0, 8, 0, 5), Size = UDim2.fromOffset(12, 5), BackgroundTransparency = 0.25, Parent = face })
	Make.corner(shine, 0.5)
	local label = kit:text("button", o.text or "", { Name = "Label", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), color = Color3.new(1, 1, 1), Parent = face })

	local button: any = { root = root, face = face, label = label, enabled = true }
	local color = o.hue or "main"
	function button.set(new: { [string]: any })
		if new.enabled ~= nil then
			button.enabled = new.enabled
		end
		color = new.hue or color
		local hue = if button.enabled then t.hue[color] else t.hue.off
		assert(hue, `there is no hue "{color}" in the theme`)
		fade.Color = ColorSequence.new(hue.top, hue.bottom)
		lip.BackgroundColor3 = hue.bottom:Lerp(t.ink, 0.35)
		shine.Visible = button.enabled
		if new.text then
			label.Text = new.text
			local size = root.Size
			if size.X.Scale == 0 then -- a long word gets smaller instead of running over the edge
				label.TextSize = Letters.fit(new.text, size.X.Offset - 12, t.role.button.size)
			end
		end
	end
	local function sink(down: boolean)
		Make.tween(face, t.time.press, { Position = UDim2.fromScale(0, if down then LIP else 0) })
	end
	root.MouseButton1Down:Connect(function()
		sink(button.enabled)
	end)
	root.MouseButton1Up:Connect(function()
		sink(false)
	end)
	root.MouseLeave:Connect(function()
		sink(false)
	end)
	root.Activated:Connect(function() -- finger, mouse and gamepad
		if button.enabled and o.onTap then
			o.onTap()
		end
	end)
	button.set({ text = o.text or "", enabled = o.enabled ~= false })
	return button
end
