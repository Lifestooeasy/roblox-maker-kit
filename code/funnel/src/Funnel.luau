--!strict
-- Funnel.luau: where somebody new stops. Steps in order, and beside them "did": what they did, in whatever order. SERVER. No Roblox in here.
--   local funnel = Funnel.new("first1", { "joined", "play", "build", "day2" }, function(kind, name, index) end)      kind: "step" or "did"
--   funnel.begin(saved, day)                 only for a save that is new; whoever played before is in no funnel. day: math.floor(os.time() / 86400)
--   funnel.did(saved, "build")               it has happened. Once is enough, more often does no harm
--   funnel.back(saved, day)                  they are here again: another day counts as "day2"
-- A step is told only when all before it are done: Roblox takes a step that was left out for done. So whoever never does a step stops there, and "did" says what they did all the same.
-- WHOEVER CHANGES THE STEPS GIVES THE FUNNEL ANOTHER NAME: else old and new players are mixed up in one picture.
local Funnel = {}

function Funnel.new(name: string, steps: { string }, say: (kind: string, name: string, index: number) -> ())
	local funnel = {}
	local function mine(saved: any): any
		return if type(saved.funnels) == "table" then saved.funnels[name] else nil
	end
	function funnel.did(saved: any, what: string)
		local c, at = mine(saved), table.find(steps, what)
		if not c or c.did[what] then
			return
		end
		c.did[what] = true
		say("did", what, at or 0)
		while c.at < #steps and c.did[steps[c.at + 1]] do
			c.at += 1
			say("step", steps[c.at], c.at)
		end
	end
	function funnel.begin(saved: any, day: number)
		saved.funnels = saved.funnels or {}
		if not saved.funnels[name] then
			saved.funnels[name] = { did = {}, at = 0, day = day }
			funnel.did(saved, steps[1])
		end
	end
	function funnel.back(saved: any, day: number)
		local c = mine(saved)
		if c and day > c.day then
			funnel.did(saved, "day2")
		end
	end
	return funnel
end
return Funnel
