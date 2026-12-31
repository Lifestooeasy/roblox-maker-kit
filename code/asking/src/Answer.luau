--!strict
-- Answer.luau: the sign at the first touch: what was pressed shakes from that very moment until the server has answered; after 3 seconds one line says why it takes so long. DEVICE.
--   local answer = Answer.new(function() toast("Slow connection...") end)
--   button.Activated:Connect(function()
--       local stop = answer.wait(button)      it shakes, at least a quarter of a second
--       local ok = ask("buy", "Hat")
--       stop()
--       if not ok then answer.no(button) end  it shakes its head
--   end)
-- Nobody presses twice when the button has answered. Players with reduced motion get a paler button in place of the shaking.
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Answer = { LEAST = 0.25, SLOW = 3 }
local QUICK, EDGE = 34, 5 -- how fast; how many points its edge moves

export type Answer = { wait: (button: GuiObject) -> () -> (), no: (button: GuiObject) -> () }

function Answer.new(slow: (() -> ())?): Answer
	local busy: { [GuiObject]: { n: number } } = {}
	local function rock(o: GuiObject, turn: (t: number) -> number?, after: () -> ())
		local base, pale, t = o.Rotation, o.BackgroundTransparency, 0
		local calm = GuiService.ReducedMotionEnabled
		local reach = math.clamp(math.deg(EDGE / math.max(20, o.AbsoluteSize.X / 2)), 1.2, 7) -- a wide button turns less
		local link: RBXScriptConnection
		link = RunService.Heartbeat:Connect(function(dt: number)
			t += dt
			local by = if o.Parent then turn(t) else nil
			if by and calm then
				o.BackgroundTransparency = math.max(pale, 0.4)
			elseif by then
				o.Rotation = base + by * reach
			else
				link:Disconnect()
				o.Rotation, o.BackgroundTransparency = base, pale
				after()
			end
		end)
	end
	local answer = {}
	function answer.wait(o: GuiObject): () -> ()
		local mine = busy[o]
		if mine then
			mine.n += 1 -- twice at once is once
		else
			local new = { n = 1 }
			busy[o], mine = new, new
			rock(o, function(t: number): number?
				return if new.n > 0 or t < Answer.LEAST then math.sin(t * QUICK) else nil
			end, function()
				busy[o] = nil
			end)
		end
		local over = false
		if slow then
			task.delay(Answer.SLOW, function()
				if not over then
					slow()
				end
			end)
		end
		return function()
			if not over then
				over = true
				mine.n -= 1
			end
		end
	end
	function answer.no(o: GuiObject)
		if not busy[o] then
			busy[o] = { n = 0 }
			rock(o, function(t: number): number?
				return if t < 0.32 then math.sin(t / 0.32 * math.pi * 4) * (1 - t / 0.32) else nil
			end, function()
				busy[o] = nil
			end)
		end
	end
	return answer
end

return Answer
