--!strict
-- Make.luau: objects in one breath.
--   make("Frame", { Name = "Box", Size = size, child1, child2 })     entries without a name become children, in that order
--   Make.row({ gap = 8, x = "center", child1, child2 })              side by side;  Make.col: one below the other
--   Make.tween(object, 0.2, { Position = there })
local TweenService = game:GetService("TweenService")
local Make = {}

local PLAIN = { BorderSizePixel = 0, BackgroundTransparency = 1, BackgroundColor3 = Color3.new(1, 1, 1) }
local FIRST: { [string]: { [string]: any } } = { -- Roblox's own defaults are grey boxes with a border
	Frame = PLAIN, TextLabel = PLAIN, TextButton = PLAIN, ImageLabel = PLAIN, ViewportFrame = PLAIN,
	ScreenGui = { ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling },
}

function Make.make(class: string, props: { [any]: any }): any
	local object: any = (Instance.new :: any)(class)
	for key, value in FIRST[class] or ({} :: { [string]: any }) do
		object[key] = value
	end
	for key, value in props do
		if type(key) == "string" and key ~= "Parent" then
			object[key] = value
		end
	end
	for i = 1, table.maxn(props) do
		local child = props[i]
		if child then -- `condition and child` may stand in the list
			if child:IsA("GuiObject") and child.LayoutOrder == 0 then
				child.LayoutOrder = i
			end
			child.Parent = object
		end
	end
	object.Parent = props.Parent -- last: everything is in place when it appears
	return object
end
local make = Make.make

local function stack(direction: Enum.FillDirection, o: { [any]: any }): any
	local gap, x, y, pad = o.gap or 8, o.x or "Left", o.y or (if direction == Enum.FillDirection.Horizontal then "Center" else "Top"), o.pad
	o.gap, o.x, o.y, o.pad = nil, nil, nil, nil
	local frame = make("Frame", o)
	make("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = direction, Padding = UDim.new(0, gap),
		HorizontalAlignment = (Enum.HorizontalAlignment :: any)[x], VerticalAlignment = (Enum.VerticalAlignment :: any)[y], Parent = frame,
	})
	if pad then
		local p = UDim.new(0, pad)
		make("UIPadding", { PaddingLeft = p, PaddingRight = p, PaddingTop = p, PaddingBottom = p, Parent = frame })
	end
	return frame
end
function Make.row(o: { [any]: any }): any
	return stack(Enum.FillDirection.Horizontal, o)
end
function Make.col(o: { [any]: any }): any
	return stack(Enum.FillDirection.Vertical, o)
end

function Make.corner(object: any, round: number) -- below 1: a share of the shorter side; from 1 on: points
	make("UICorner", { CornerRadius = if round < 1 then UDim.new(round, 0) else UDim.new(0, round), Parent = object })
end
function Make.fade(object: any, hue: { top: Color3, bottom: Color3 }): any -- from above to below
	object.BackgroundTransparency, object.BackgroundColor3 = 0, Color3.new(1, 1, 1)
	return make("UIGradient", { Rotation = 90, Color = ColorSequence.new(hue.top, hue.bottom), Parent = object })
end

function Make.tween(object: any, seconds: number, goal: { [string]: any })
	TweenService:Create(object, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
end

return Make
