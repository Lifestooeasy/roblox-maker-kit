--!strict
-- Undo.luau: take back the last steps. Each step keeps how to do the opposite. No Roblox.
--   local undo = Undo.new()      Undo.note(undo, function() ... put it back ... end)      Undo.back(undo)
local Undo = {}
Undo.MOST = 30

export type Undo = { steps: { () -> () } }

function Undo.new(): Undo
	return { steps = {} }
end

function Undo.note(u: Undo, back: () -> ())
	table.insert(u.steps, back)
	if #u.steps > Undo.MOST then
		table.remove(u.steps, 1)
	end
end

function Undo.back(u: Undo): boolean
	local step = table.remove(u.steps)
	if step then
		step()
	end
	return step ~= nil
end

return Undo
