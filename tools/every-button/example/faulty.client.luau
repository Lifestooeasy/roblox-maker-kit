-- A screen with one fault of every kind, and one good button. Only for the test and for looking at what the check says.
local gui = Instance.new("ScreenGui")
gui.Name = "Main"
local function button(name: string, x: number, y: number, w: number, h: number): TextButton
	local b = Instance.new("TextButton")
	b.Name, b.Text = name, name
	b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	b.Parent = gui
	return b
end
local count = Instance.new("TextLabel")
count.Name, count.Text, count.Position, count.Size, count.Parent = "Count", "0", UDim2.fromOffset(300, 10), UDim2.fromOffset(100, 40), gui
local coins = 0
local function add()
	coins += 1
	count.Text = tostring(coins)
end

local good = button("Good", 20, 60, 100, 50) -- answers at once, and counts once until it is ready again
local busy = false
good.Activated:Connect(function()
	if busy then
		return
	end
	busy = true
	add()
	task.delay(1, function()
		busy = false
	end)
end)
button("Dead", 140, 60, 100, 50) -- nobody listens
button("Slow", 260, 60, 100, 50).Activated:Connect(function() -- answers, but only after a second
	task.wait(1)
	count.Text = "at last"
end)
local small = button("Small", 380, 60, 30, 30)
small.Activated:Connect(function()
	small.Text = "yes"
end)
local under = button("Under", 20, 140, 100, 50)
under.Activated:Connect(function()
	under.Text = "yes"
end)
local lid = Instance.new("Frame")
lid.Name, lid.Active, lid.BackgroundTransparency = "Lid", true, 1 -- nobody sees it, and it takes the taps
lid.Position, lid.Size, lid.ZIndex, lid.Parent = UDim2.fromOffset(10, 130), UDim2.fromOffset(120, 70), 5, gui
button("Twice", 140, 140, 100, 50).Activated:Connect(add)
local broken = button("Broken", 260, 140, 100, 50)
broken.Activated:Connect(function()
	broken.Text = "oh"
	error("no such thing")
end)
gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
