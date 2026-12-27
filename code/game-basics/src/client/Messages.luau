--!strict
-- Messages.luau: short messages that go by themselves, and a box that asks "are you sure?".
--   local messages = Messages.new(kit, screen)
--   messages.toast("Saved")                messages.toast("Not enough coins", "danger")
--   messages.sure("Sell the hat?", "Sell", function() calls.sell.send("Hat") end)
-- Text that another player has typed: through Filter.luau first, on the server.
local Messages = {}
local STAY, MOST = 3, 3 -- seconds; so many at once, the oldest makes room

function Messages.new(kit: any, screen: any)
	local list = Instance.new("Frame")
	list.Name, list.BackgroundTransparency, list.ZIndex = "Toasts", 1, 30 -- above the pop-ups (20)
	list.AnchorPoint, list.Position, list.Size = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 62), UDim2.new(1, -24, 0, 0)
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment, layout.Padding, layout.SortOrder = Enum.HorizontalAlignment.Center, UDim.new(0, 6), Enum.SortOrder.LayoutOrder
	layout.Parent = list
	list.Parent = screen.view

	local open: { { text: string, card: any } } = {}
	local count = 0
	local function close(one: any)
		local at = table.find(open, one)
		if at then
			table.remove(open, at)
			one.card:Destroy()
		end
	end

	local messages = {}
	function messages.toast(text: string, hue: string?)
		for _, one in table.clone(open) do
			if one.text == text then -- the same again: not two of them, but a fresh one
				close(one)
			end
		end
		while #open >= MOST do
			close(open[1])
		end
		count += 1
		local label = kit:text("name", text, { TextWrapped = true, color = if hue then Color3.new(1, 1, 1) else nil })
		local widest = Instance.new("UISizeConstraint")
		widest.MaxSize, widest.Parent = Vector2.new(360, math.huge), label
		local card = kit:card({ Name = "Toast", pad = 10, AutomaticSize = Enum.AutomaticSize.XY, LayoutOrder = count, label })
		if hue then
			local colour = kit.theme.hue[hue]
			card.UIGradient.Color = ColorSequence.new(colour.top, colour.bottom)
		end
		card.Parent = list
		local one = { text = text, card = card }
		table.insert(open, one)
		task.delay(STAY, close, one)
	end

	-- The button that does it says what it does ("Sell"), not "OK". Closing the box is "no".
	function messages.sure(question: string, yes: string, fn: () -> ())
		local box: any
		local go = kit:button({ name = "Yes", text = yes, hue = "danger", onTap = function()
			box.close()
			fn()
		end })
		local no = kit:button({ name = "No", text = "No", hue = "quiet", onTap = function()
			box.close()
		end })
		local row = Instance.new("Frame")
		row.Name, row.BackgroundTransparency, row.Size = "Answers", 1, UDim2.new(1, 0, 0, 56)
		no.root.Parent, go.root.Parent = row, row
		go.root.AnchorPoint, go.root.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
		local text = kit:text("body", question, { Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true })
		box = screen.popup("Are you sure?", { text, row })
		return box
	end
	return messages
end

return Messages
