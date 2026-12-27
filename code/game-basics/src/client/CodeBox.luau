--!strict
-- CodeBox.luau: a field for typing in a code, and a button that sends it.
--   CodeBox.open(kit, screen, function(text) calls.code.send(text) end)
local CodeBox = {}

function CodeBox.open(kit: any, screen: any, send: (text: string) -> ()): any
	local theme = kit.theme
	local field = Instance.new("TextBox")
	field.Name, field.Size, field.Text, field.PlaceholderText = "Field", UDim2.new(1, 0, 0, 48), "", "Your code"
	field.ClearTextOnFocus, field.TextSize, field.FontFace = false, 20, theme.role.name.font
	field.TextColor3, field.PlaceholderColor3, field.BackgroundColor3 = theme.text, theme.dim, theme.line
	local round = Instance.new("UICorner")
	round.CornerRadius, round.Parent = UDim.new(0, 10), field
	local box: any
	local go = kit:button({ name = "Send", text = "Send", hue = "good", onTap = function()
		if field.Text ~= "" then
			send(string.sub(field.Text, 1, 30))
			box.close()
		end
	end })
	box = screen.popup("Code", { field, go.root })
	return box
end

return CodeBox
