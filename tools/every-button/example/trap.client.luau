-- Looks fine, each button by itself. But whoever presses Help and then Go stands there without any button.
local gui = Instance.new("ScreenGui")
gui.Name = "Main"
local helped = false
for i, name in { "Go", "Help" } do
	local b = Instance.new("TextButton")
	b.Name, b.Text, b.Position, b.Size = name, name, UDim2.fromOffset(i * 120, 60), UDim2.fromOffset(100, 50)
	b.Activated:Connect(function()
		if name == "Help" then
			helped = not helped
			b.Text = if helped then "Close" else "Help"
		else
			b.Visible = false
			gui.Help.Visible = not helped
			task.delay(1, function()
				b.Visible = not helped
				gui.Help.Visible = not helped
			end)
		end
	end)
	b.Parent = gui
end
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
