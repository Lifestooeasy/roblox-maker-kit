--!strict
-- Versions.luau: opens what is stored for a player, however old it is. No Roblox in here.
-- A save carries its version `v`. When you change its shape you add ONE step at the end of `steps`; old saves walk through all steps they have missed.
-- Never change or remove a step that has been live: somebody's save still needs it.
local Versions = {}

export type Shape = {
	blank: () -> { [string]: any }, -- the save of a new player, in today's shape
	steps: { (saved: any) -> () }, -- steps[1] turns version 1 into version 2, and so on
	problem: ((saved: any) -> string?)?, -- what is wrong with a save, or nil
}

local function copy(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local out = {}
	for key, one in value do
		out[key] = copy(one)
	end
	return out
end
Versions.copy = copy

function Versions.now(shape: Shape): number
	return #shape.steps + 1
end

-- stored: what the data store gave, nil for a new player. Returns the save, or nil and why. NEVER write over a save that did not open.
function Versions.open(shape: Shape, stored: any): (any, string?)
	if stored == nil then
		local new = shape.blank()
		new.v = Versions.now(shape)
		return new, nil
	elseif type(stored) ~= "table" or type(stored.v) ~= "number" then
		return nil, "this is not a save"
	elseif stored.v > Versions.now(shape) then
		return nil, `version {stored.v} is newer than this server ({Versions.now(shape)})`
	end
	local saved = copy(stored) -- a step that breaks halfway leaves the stored one as it was
	while saved.v < Versions.now(shape) do
		local ok, why = pcall(shape.steps[saved.v] :: any, saved)
		if not ok then
			return nil, `the step from version {saved.v} broke: {why}`
		end
		saved.v += 1
	end
	local problem = if shape.problem then shape.problem(saved) else nil
	if problem then
		return nil, problem
	end
	return saved, nil
end

return Versions
