--!strict
-- Screen.luau: a whole screen: colour to the very edge, content inside what notch and home bar leave free, a header beside Roblox's own buttons, a body.
-- It fits itself again when the window changes or the phone is turned.
--   local s = kit:screen({ name = "Shop", title = "Shop", parent = playerGui, page = true })
--   s.body              put things in here         s.right      the right end of the header (coins)
--   s.popup("Sure?", { child1, child2 })           a card over everything, with a close button; returns { card, close }
--   s.close()
-- page = false: no background, the game stays visible behind it. onFit(width, height): called with the size of the body in points, now and after every change.
local GuiService = game:GetService("GuiService")
local Make = require("./Make")
local Fit = require("./Fit")
local make = Make.make
local SIDE, HEAD = 12, 58 -- points: air at the sides; the height of the header, as tall as Roblox's own buttons

return function(kit: any, o: { [string]: any }): any
	local t = kit.theme
	local order = o.order or 10
	local back = make("ScreenGui", { Name = o.name .. "Page", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = order, Parent = o.parent })
	local main = make("ScreenGui", { Name = o.name, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = order + 1, Parent = o.parent })
	if o.page ~= false then
		Make.fade(make("Frame", { Name = "Page", Active = true, Size = UDim2.fromScale(1, 1), Parent = back }), t.page)
	end
	local scale = make("UIScale", {})
	local view = make("Frame", { Name = "View", Parent = main, scale })
	local left = Make.row({ Name = "Left", gap = 10, Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
	local right = Make.row({ Name = "Right", gap = 10, x = "Right", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X })
	local header = make("Frame", { Name = "Header", Parent = view, left, right })
	if o.title then
		kit:text("title", o.title, { Parent = left })
	end
	local body = make("Frame", { Name = "Body", Position = UDim2.fromOffset(SIDE, HEAD), Parent = view })

	local screen: any = { main = main, back = back, view = view, left = left, right = right, body = body, width = 0, height = 0 }
	local function fit()
		local size = main.AbsoluteSize
		if size.X < 1 or size.Y < 1 then
			return -- not measured yet; it comes again when it is
		end
		local s = Fit.scale(size.X, size.Y)
		local w, h = size.X / s, size.Y / s
		-- Roblox's own buttons stand at the left end of the top bar: the header begins behind them
		local bar = GuiService.TopbarInset
		local from = if bar.Width > 0 then math.max(SIDE, (bar.Min.X - main.AbsolutePosition.X) / s + 8) else SIDE
		scale.Scale = s
		view.Size = UDim2.fromOffset(w, h)
		header.Position, header.Size = UDim2.fromOffset(from, 0), UDim2.fromOffset(w - from - SIDE, HEAD)
		body.Size = UDim2.fromOffset(w - 2 * SIDE, h - HEAD - SIDE)
		screen.width, screen.height = w - 2 * SIDE, h - HEAD - SIDE
		if o.onFit then
			o.onFit(screen.width, screen.height)
		end
	end
	main:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	local barLink = GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
	fit()

	function screen.popup(title: string, children: { any }): any
		local scrim = make("TextButton", { Name = "Popup", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1), BackgroundColor3 = t.ink, BackgroundTransparency = 0.35, ZIndex = 20, Parent = view })
		local close = kit:button({ name = "Close", text = "X", hue = "danger", size = UDim2.fromOffset(t.touch, t.touch), onTap = function()
			scrim:Destroy()
		end })
		local head = make("Frame", { Name = "Head", Size = UDim2.new(1, 0, 0, t.touch), kit:text("title", title, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5) }), close.root })
		close.root.AnchorPoint, close.root.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
		local card = kit:card({ Name = "Card", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(math.min(420, screen.width), 0), AutomaticSize = Enum.AutomaticSize.Y, gap = 12, pad = 14, Parent = scrim, head, table.unpack(children) })
		return { root = scrim, card = card, close = function()
			scrim:Destroy()
		end }
	end
	function screen.close()
		barLink:Disconnect()
		back:Destroy()
		main:Destroy()
	end
	return screen
end
