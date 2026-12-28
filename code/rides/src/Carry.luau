--!strict
-- Carry.luau: the player stands or walks on a thing that is anchored and moved by CFrame (a LocalScript). Roblox does not take them along by itself.
--   * Each frame: whoever is over the deck gets the same move and turn that the deck made since the last frame. They can still walk and jump.
--   * The device owns its own character, so this is seen by everybody.
--
--   local carry = Carry.new(deck)                       deck: the BasePart one stands on
--   RunService.PreSimulation:Connect(function() deck.CFrame = ...; carry(Players.LocalPlayer.Character) end)
local Carry = {}
Carry.HIGH = 8 -- studs above the deck that still count (a jump stays on the bus)

-- Is this point over the deck? deck: the CFrame and Size of the part.
function Carry.over(deck: CFrame, size: Vector3, at: Vector3): boolean
	local p = deck:PointToObjectSpace(at)
	return math.abs(p.X) <= size.X / 2 and math.abs(p.Z) <= size.Z / 2 and p.Y >= 0 and p.Y <= size.Y / 2 + Carry.HIGH
end

function Carry.new(deck: BasePart): (character: Model?) -> boolean
	local before = deck.CFrame
	return function(character: Model?): boolean
		local now, was = deck.CFrame, before
		before = now
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root or not Carry.over(was, deck.Size, root.Position) then
			return false
		end
		if now ~= was then
			root.CFrame = now * was:ToObjectSpace(root.CFrame)
		end
		return true
	end
end

return Carry
