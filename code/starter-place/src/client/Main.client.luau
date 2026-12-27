--!strict
-- Main.client.luau: the screen. It shows what the server says and tells it when the button is pressed. It adds up nothing by itself.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local kitFolder = ReplicatedStorage:WaitForChild("kit")
local Kit = (require :: any)(kitFolder:WaitForChild("Kit"))
local Theme = (require :: any)(kitFolder:WaitForChild("Theme"))
local press = ReplicatedStorage:WaitForChild("Press") :: RemoteEvent
local player = Players.LocalPlayer
local WORDS: { [string]: string } = { loading = "Loading", ready = "Press me", refused = "Closed" }

local kit = Kit.new(Theme.Day)
local screen = kit:screen({ name = "Main", title = "My game", page = false, parent = player:WaitForChild("PlayerGui") })
local coins = kit:counter({ value = 0, parent = screen.right })
local button = kit:button({ name = "Press", hue = "good", enabled = false, size = UDim2.fromOffset(240, 88), parent = screen.body, onTap = function()
	press:FireServer()
end })
button.root.AnchorPoint, button.root.Position = Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -8) -- between the stick and the jump button of a phone

local function showCoins()
	coins.set(player:GetAttribute("Coins") or 0)
end
local function showSave()
	local state = player:GetAttribute("Save") :: string? or "loading"
	button.set({ text = WORDS[state] or WORDS.loading, enabled = state == "ready" })
	button.label.TextSize = 30
	if state == "refused" then
		screen.popup("Your save", { kit:text("body", "We could not open it. Nothing is lost. Please come back later.", {
			Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true,
		}) })
	end
end
player:GetAttributeChangedSignal("Coins"):Connect(showCoins)
player:GetAttributeChangedSignal("Save"):Connect(showSave)
showCoins()
showSave()
