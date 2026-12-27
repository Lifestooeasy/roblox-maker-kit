-- A LocalScript, in StarterPlayerScripts. Poly lies in ReplicatedStorage, in a folder "shapes".
local Poly = require(game:GetService("ReplicatedStorage"):WaitForChild("shapes"):WaitForChild("Poly"))
local hex = Color3.fromHex
local GREEN, BARK, WALL, ROOF, WOOD, GLASS, STONE = hex("6CC04A"), hex("8A5A36"), hex("FFF1D6"), hex("E5604D"), hex("7A4B2E"), hex("8ADFFF"), hex("A9AFBD")

-- Everything is drawn around 0, 0, 0 with its foot at height 0, and then put where it belongs.
local function leaves(middle: Vector3, normal: Vector3): Color3 -- lighter on top, darker below
	return GREEN:Lerp(if normal.Y > 0 then hex("D8F06A") else hex("2E7D4F"), math.abs(normal.Y) * 0.55)
end
local function tree(seed: number): BasePart
	local p = Poly.new(seed)
	p:turned(CFrame.new(), { { 0, 0 }, { 0.9, 0 }, { 0.5, 1.4 }, { 0.4, 4 } }, 6, BARK, 0.1)
	p:ball(CFrame.new(0, 5.4, 0), Vector3.new(2.6, 2.1, 2.6), leaves)
	p:ball(CFrame.new(1.5, 4.3, 0.9), Vector3.new(1.5, 1.2, 1.5), leaves, 0)
	p:ball(CFrame.new(-0.6, 7.2, 0.3), Vector3.new(1.6, 1.3, 1.6), leaves)
	return p:build("Tree", true)
end

local function house(): BasePart -- its front looks towards +Z
	local p = Poly.new(4)
	p:box(CFrame.new(0, 0.3, 0), Vector3.new(9, 0.6, 7), STONE)
	p:box(CFrame.new(0, 3.1, 0), Vector3.new(8, 5, 6), WALL)
	p:roof(CFrame.new(0, 7.1, 0), Vector3.new(9.2, 3, 7.4), ROOF, WALL)
	p:box(CFrame.new(2.6, 7.9, -1.2), Vector3.new(1, 3, 1), STONE) -- the chimney
	p:box(CFrame.new(-1.9, 2.1, 3.05), Vector3.new(1.7, 3, 0.3), WOOD)
	p:ball(CFrame.new(-1.35, 2.1, 3.25), Vector3.one * 0.14, hex("FFD23F"), 0) -- the door knob
	p:box(CFrame.new(-1.9, 0.3, 4), Vector3.new(2.2, 0.4, 1.2), STONE)
	p:box(CFrame.new(1.7, 3.3, 3.05), Vector3.new(2.3, 1.9, 0.2), WOOD)
	p:box(CFrame.new(1.7, 3.3, 3.1), Vector3.new(1.9, 1.5, 0.25), GLASS)
	p:box(CFrame.new(1.7, 2.2, 3.35), Vector3.new(2.5, 0.5, 0.7), ROOF) -- the flower box
	for i = -1, 1 do
		p:ball(CFrame.new(1.7 + i * 0.75, 2.65, 3.4), Vector3.one * 0.38, if i == 0 then hex("FF8FC0") else hex("FFD23F"), 0)
	end
	return p:build("House")
end

-- where it stands times how it is turned times how it was drawn
local home = house()
home.CFrame = CFrame.new(0, 0, -30) * home.CFrame
home.Parent = workspace
for i, x in { -10, 9, 14 } do
	local one = tree(i)
	one.CFrame = CFrame.new(x, 0, -30 + i * 2) * CFrame.Angles(0, i * 2, 0) * one.CFrame
	one.Parent = workspace
end
