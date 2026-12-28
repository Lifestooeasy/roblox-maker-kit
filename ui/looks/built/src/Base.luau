--!strict
-- Base.luau: what both looks share: making objects, corners, lines, words, and a press.
local Base = {}
local Tween = game:GetService("TweenService")

function Base.make(class: string, props: { [string]: any }, parent: Instance?): any
	local o = Instance.new(class) :: any
	for k, v in props do
		o[k] = v
	end
	o.Parent = parent
	return o
end

-- a plain frame without Roblox's grey and border
function Base.frame(parent: Instance?, props: { [string]: any }): any
	local all: { [string]: any } = { BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1) }
	for k, v in props do
		all[k] = v
	end
	return Base.make("Frame", all, parent)
end

function Base.corner(o: Instance, points: number)
	Base.make("UICorner", { CornerRadius = UDim.new(0, points) }, o)
end

function Base.line(o: Instance, colour: Color3, thick: number, see: number?): any
	return Base.make("UIStroke", { Color = colour, Thickness = thick, Transparency = see or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

-- white words with a line round the letters. size is in points; line 0 for none
function Base.words(parent: Instance, text: string, size: number, font: Enum.Font, colour: Color3, ink: Color3, line: number): any
	local label = Base.make("TextLabel", {
		Name = "Words", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Text = text, TextSize = size,
		Font = font, TextColor3 = colour, TextWrapped = true, ZIndex = 5,
	}, parent)
	if line > 0 then
		Base.make("UIStroke", { Color = ink, Thickness = line, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual }, label)
	end
	return label
end

-- a clear button over o. down(true) while a finger is on it, down(false) after
function Base.tap(o: Instance, down: (boolean) -> (), onTap: (() -> ())?): any
	local button = Base.make("TextButton", { Name = "Tap", BackgroundTransparency = 1, Text = "", Size = UDim2.fromScale(1, 1), ZIndex = 10 }, o)
	button.MouseButton1Down:Connect(function()
		down(true)
	end)
	button.MouseButton1Up:Connect(function()
		down(false)
	end)
	button.MouseLeave:Connect(function()
		down(false)
	end)
	if onTap then
		button.Activated:Connect(onTap)
	end
	return button
end

function Base.move(o: Instance, seconds: number, goal: { [string]: any })
	Tween:Create(o, TweenInfo.new(seconds, Enum.EasingStyle.Quad), goal):Play()
end

return Base
