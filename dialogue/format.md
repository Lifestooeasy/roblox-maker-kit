# Lines as data

Keep lines out of your game logic. Then you can edit and check them without touching code.

## The shape

One `ModuleScript` per character:

```lua
-- ModuleScript "Pib"
return {
	name = "PIB",
	colour = Color3.fromRGB(90, 140, 80),
	scenes = {
		greet = {
			{ face = "glad", text = "A visitor!\nDo you like soup?" },
			{ face = "calm", text = "I need three onions.", highlight = "three onions" },
		},
		again = {
			{ face = "calm", text = "Back for soup?" },
		},
		win = {
			{ face = "surprised", text = "{count} onions!\nYou star." },
		},
	},
}
```

`\n` starts a new row. `{count}` is filled in by the game.

## Show them

A `LocalScript`, placed inside a `ScreenGui` in `StarterGui`, next to a module named `Pib`. The whole box is a button: one tap shows all the text, the next tap goes on.

```lua
local RunService = game:GetService("RunService")
local pib = require(script.Parent:WaitForChild("Pib"))

local box = Instance.new("TextButton")
box.AnchorPoint = Vector2.new(0.5, 1)
box.Position = UDim2.fromScale(0.5, 0.82)
box.Size = UDim2.fromScale(0.6, 0.18)
box.AutoButtonColor = false
box.TextSize = 22
box.TextWrapped = true
box.RichText = true
box.TextColor3 = Color3.new(1, 1, 1)
box.Visible = false
box.Parent = script.Parent

local LETTERS_PER_SECOND = 40
local lines, index, shown, typing = {}, 0, 0, nil

local function fill(text: string, values: { [string]: any }): string
	return (string.gsub(text, "{(%w+)}", function(key)
		return tostring(values[key] or "")
	end))
end

local function finishTyping()
	if typing then
		typing:Disconnect()
		typing = nil
	end
	box.MaxVisibleGraphemes = -1 -- show everything
end

local function show(i: number, values)
	finishTyping()
	index = i
	local line = lines[i]
	box.Visible = line ~= nil
	if not line then
		return
	end

	local text = fill(line.text, values)
	if line.highlight then
		local a, b = string.find(text, line.highlight, 1, true)
		if a then
			text = string.sub(text, 1, a - 1)
				.. '<font color="#FFE066">' .. line.highlight .. "</font>"
				.. string.sub(text, b + 1)
		end
	end
	box.Text = text

	shown = 0
	box.MaxVisibleGraphemes = 0
	typing = RunService.Heartbeat:Connect(function(dt)
		shown += dt * LETTERS_PER_SECOND
		box.MaxVisibleGraphemes = math.floor(shown)
		if shown >= utf8.len(box.ContentText) then
			finishTyping()
		end
	end)
end

local values = {}

local function talk(character, scene: string, newValues)
	lines = character.scenes[scene] or {}
	values = newValues or {}
	box.BackgroundColor3 = character.colour
	show(1, values)
end

box.Activated:Connect(function()
	if typing then
		finishTyping()
	else
		show(index + 1, values)
	end
end)

talk(pib, "greet")
```

`face` is not used here. Use it to pick a picture of the character.

This example puts plain text into rich text. Only use your own lines this way, not text typed by players.

## A small checker

Run it in the Studio command bar. Change the folder to where your modules are.

```lua
local folder = game.ReplicatedStorage.Lines
local NEEDED = { "greet", "again", "win" }

for _, module in folder:GetChildren() do
	local data = require(module)
	for _, name in NEEDED do
		if not data.scenes[name] then
			warn(module.Name, "is missing scene", name)
		end
	end
	for scene, lines in data.scenes do
		if #lines > 6 then
			warn(module.Name, scene, "has too many boxes")
		end
		for i, line in lines do
			local rows = string.split(line.text, "\n")
			if #rows > 3 then
				warn(module.Name, scene, i, "has too many rows")
			end
			for _, row in rows do
				if utf8.len(row) > 30 then
					warn(module.Name, scene, i, "row too long:", row)
				end
			end
			if line.highlight and not string.find(line.text, line.highlight, 1, true) then
				warn(module.Name, scene, i, "highlight not in text")
			end
		end
	end
end
print("lines checked")
```

Break one line on purpose once, to see that the checker notices.

## When you have many characters

Write plain text files (one per character), and let a small script check them and turn them into these modules. Never edit the generated modules by hand.
