--!strict
-- Flail.luau: how somebody looks while held, flying and getting up: the CFrame of the body and the swing of arms and legs, worked out from the time.
-- For figures of anchored parts (no Humanoid). The origin of a figure is the ground between its feet.
--
--   root = Flail.body(toss, now)                         CFrame for the whole figure
--   arm, leg = Flail.limbs(toss.phase, now)              radians: turn arms and legs by this around shoulder and hip, one side +, the other -
local Flail = {}

function Flail.body(b: any, now: number): CFrame
	if b.phase == "held" then
		local head = Vector3.new(b.x, b.y, b.z)
		local feet = Vector3.new(b.x + b.ox, b.y - math.sqrt(math.max(0.01, (1.05 * b.tall) ^ 2 - b.ox ^ 2 - b.oz ^ 2)), b.z + b.oz)
		local up = (head - feet).Unit
		local side = up:Cross(Vector3.zAxis).Unit
		return CFrame.fromMatrix(feet, side, up)
	elseif b.phase == "fly" then
		local half = Vector3.new(0, b.tall / 2, 0) -- tumbles round its middle, not round its feet
		return CFrame.new(Vector3.new(b.x, b.y, b.z) + half) * CFrame.Angles(b.spin, 0, 0) * CFrame.new(-half)
	elseif b.phase == "up" then
		local lie = math.clamp(1 - b.t / 0.8, 0, 1) -- flat on the back, then up
		return CFrame.new(b.x, b.y + 0.2 * b.tall * lie, b.z) * CFrame.Angles(lie * math.rad(85) + 0.1 * math.sin(now * 14) * lie, 0, 0)
	end
	return CFrame.new(b.x, b.y, b.z)
end

function Flail.limbs(phase: string, now: number): (number, number)
	if phase == "held" then
		return 2.2 + 0.7 * math.sin(now * 22), 0.8 * math.sin(now * 17)
	elseif phase == "fly" then
		return 2.6, 0.5 * math.sin(now * 12)
	end
	return 0, 0
end

return Flail
