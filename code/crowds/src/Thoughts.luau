--!strict
-- Thoughts.luau: small bubbles over the heads of a few residents, so a crowd seems to think without anybody tapping. A LocalScript uses it.
--   * A few bubbles are made once and handed round. Only somebody near the camera who has said something a moment ago gets one.
--   * A bubble stays on its head until its time is over: none jumps from one to another.
--
--   local thoughts = Thoughts.new({ crowd = crowd, walkers = walkers, parent = playerGui })
--   RunService.RenderStepped:Connect(function() thoughts:frame(workspace.CurrentCamera.CFrame.Position) end)
--
-- Every word on a bubble comes from your own lists (People.luau, or `lines` of the Crowd). Text that a player typed must go through TextService first.
local Crowd = require("./Crowd")
type Person = Crowd.Person

local Thoughts = {}
Thoughts.__index = Thoughts
Thoughts.MOST = 4 -- so many at once
Thoughts.FRESH = 1 -- seconds: said no longer ago than this
Thoughts.LONG = 3 -- seconds a bubble stays
Thoughts.NEAR = 70 -- studs from the camera
Thoughts.QUIET = { idle = true } :: { [string]: boolean } -- what is not worth a bubble

-- Who gets the free bubbles: of those who just said something, the nearest ones. shown: who has one already. No Roblox in here.
function Thoughts.choose(crowd: Crowd.Crowd, ex: number, ez: number, free: number, shown: { [Person]: any }): { Person }
	local list: { { p: Person, far: number } } = {}
	for _, p in crowd.people do
		if not shown[p] and p.thought ~= "" and not Thoughts.QUIET[p.about] and crowd.now - p.since <= Thoughts.FRESH and not Crowd.hidden(p, crowd.now) then
			local x, z = Crowd.where(p, crowd.now)
			local far = (x - ex) ^ 2 + (z - ez) ^ 2
			if far <= Thoughts.NEAR ^ 2 then
				table.insert(list, { p = p, far = far })
			end
		end
	end
	table.sort(list, function(a, b)
		return if a.far ~= b.far then a.far < b.far else a.p.id < b.p.id
	end)
	local out = {}
	for i = 1, math.min(free, #list) do
		out[i] = list[i].p
	end
	return out
end

local function bubble(parent: Instance): (BillboardGui, TextLabel)
	local gui = Instance.new("BillboardGui")
	gui.Name, gui.Enabled, gui.ResetOnSpawn, gui.LightInfluence = "Thought", false, false, 0
	gui.Size, gui.StudsOffsetWorldSpace, gui.MaxDistance = UDim2.fromOffset(150, 40), Vector3.new(0, 2.2, 0), Thoughts.NEAR * 1.5
	local label = Instance.new("TextLabel")
	label.Size, label.BackgroundColor3, label.TextColor3 = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), Color3.fromRGB(30, 30, 40)
	label.TextScaled, label.TextWrapped, label.Font = true, true, Enum.Font.GothamBold
	local most = Instance.new("UITextSizeConstraint")
	most.MaxTextSize, most.Parent = 14, label
	local corner = Instance.new("UICorner")
	corner.CornerRadius, corner.Parent = UDim.new(0, 12), label
	label.Parent = gui
	gui.Parent = parent
	return gui, label
end

-- o: crowd, walkers (for the head to hang on), parent (PlayerGui)
function Thoughts.new(o: { crowd: Crowd.Crowd, walkers: any, parent: Instance, most: number? })
	local slots = {}
	for i = 1, o.most or Thoughts.MOST do
		local gui, label = bubble(o.parent)
		slots[i] = { gui = gui, label = label, person = nil :: Person?, till = 0 }
	end
	return setmetatable({ crowd = o.crowd, walkers = o.walkers, slots = slots, shown = {} :: { [Person]: boolean }, next = 0 }, Thoughts)
end

function Thoughts.frame(self: any, eye: Vector3)
	local now = self.crowd.now
	local free = {}
	for _, slot in self.slots do
		local p = slot.person
		if p and now >= slot.till then
			self.shown[p] = nil
			slot.person, p = nil, nil
		end
		if p then
			local head = self.walkers:part(p) -- it may get another body meanwhile, or none
			slot.gui.Adornee, slot.gui.Enabled = head, head ~= nil
		else
			slot.gui.Enabled = false
			table.insert(free, slot)
		end
	end
	if #free == 0 or now < self.next then
		return
	end
	self.next = now + 0.25 -- looking through everybody four times a second is enough
	for i, p in Thoughts.choose(self.crowd, eye.X, eye.Z, #free, self.shown) do
		local slot = free[i]
		slot.person, slot.till, slot.label.Text = p, now + Thoughts.LONG, p.thought
		self.shown[p] = true
	end
end

return Thoughts
