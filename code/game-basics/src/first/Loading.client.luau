--!strict
-- Loading.client.luau: what somebody sees before the game is there. A LocalScript in ReplicatedFirst: that comes to the device before everything else, so
-- it uses nothing of the kit. It goes away when the game has arrived and the save has been opened; there is no made-up waiting.
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local LONGEST = 20 -- seconds. Then it goes away whatever happens: nobody should be locked out by a loading screen

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name, gui.DisplayOrder, gui.ResetOnSpawn, gui.ScreenInsets = "Loading", 1000, false, Enum.ScreenInsets.None
local back = Instance.new("Frame")
back.Size, back.BorderSizePixel, back.BackgroundColor3, back.Active = UDim2.fromScale(1, 1), 0, Color3.fromHex("2B6BE0"), true
local label = Instance.new("TextLabel")
label.Name, label.BackgroundTransparency, label.Size, label.Text = "Word", 1, UDim2.fromScale(1, 1), "Loading"
label.TextColor3, label.TextSize, label.Font = Color3.new(1, 1, 1), 32, Enum.Font.BuilderSansExtraBold
label.Parent, back.Parent = back, gui
gui.Parent = player:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

local from, dots = os.clock(), 0
while os.clock() - from < LONGEST and (not game:IsLoaded() or player:GetAttribute("Save") == "loading") do
	dots = dots % 3 + 1
	label.Text = "Loading" .. string.rep(".", dots)
	task.wait(0.3)
end
gui:Destroy()
