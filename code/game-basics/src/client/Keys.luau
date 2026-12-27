--!strict
-- Keys.luau: a key, or a button of a gamepad, that does something. For phones make a button on the screen as well.
--   Keys.on("Settings", { Enum.KeyCode.P, Enum.KeyCode.DPadUp }, function() page.open() end)
-- Made with Roblox's Input Action System. While somebody types in the chat, nothing is pressed.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Keys = {}

function Keys.on(name: string, keys: { Enum.KeyCode }, fn: () -> ()): InputAction
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local context = gui:FindFirstChild("Keys") :: InputContext?
	if not context then
		local new = Instance.new("InputContext")
		new.Name, new.Parent = "Keys", gui
		context = new
	end
	local action = Instance.new("InputAction")
	action.Name, action.Type = name, Enum.InputActionType.Bool
	for _, key in keys do
		local binding = Instance.new("InputBinding")
		binding.KeyCode, binding.Parent = key, action
	end
	action.Pressed:Connect(function()
		if not UserInputService:GetFocusedTextBox() then
			fn()
		end
	end)
	action.Parent = context
	return action
end

return Keys
