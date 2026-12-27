--!strict
-- Live.luau: numbers and switches that you can change while the game runs, and that a slip of the finger cannot break.
--   * A number outside of its range, or a text where a number belongs, is ignored: the default stands.
--   * When Roblox does not answer, the last good value stays.
-- `read` brings the value from outside (FromConfigs.luau: ConfigService). It returns nil for a key without a live value and errors when it cannot tell.
local Live = {}
Live.__index = Live

export type Row = { value: any, least: number?, most: number? }
type Read = (key: string) -> any
export type Live = typeof(setmetatable({} :: { rows: { [string]: Row }, now: { [string]: any }, read: Read, log: (string) -> () }, Live))

local function fits(row: Row, value: any): boolean
	if type(value) ~= type(row.value) then
		return false
	elseif type(value) == "number" then
		return value == value and value >= (row.least or -math.huge) and value <= (row.most or math.huge)
	end
	return true
end

function Live.new(rows: { [string]: Row }, read: Read, log: ((string) -> ())?): Live
	local now: { [string]: any } = {}
	for key, row in rows do
		if type(row.value) == "number" and not (row.least and row.most) then
			error(`{key}: a number needs "least" and "most"`, 2)
		elseif not fits(row, row.value) then
			error(`{key}: the default itself is out of range`, 2)
		end
		now[key] = row.value
	end
	return setmetatable({ rows = rows, now = now, read = read, log = log or function(line: string)
		print(line)
	end }, Live)
end

function Live.get(self: Live, key: string): any
	local value = self.now[key]
	if value == nil then
		error(`there is no live number "{key}"`, 2)
	end
	return value
end

-- Asks for every key again (it may yield) and returns those that have changed.
function Live.refresh(self: Live): { string }
	local new, changed: { string } = {} :: { [string]: any }, {}
	for key, row in self.rows do
		local ok, value = pcall(self.read, key)
		if not ok then
			self.log(`[Live] {key}: no answer, {tostring(self.now[key])} stays ({value})`)
			value = self.now[key]
		elseif value == nil then
			value = row.value
		elseif not fits(row, value) then
			self.log(`[Live] {key}: {tostring(value)} is not allowed, {tostring(row.value)} stands`)
			value = row.value
		end
		new[key] = value
		if value ~= self.now[key] then
			table.insert(changed, key)
		end
	end
	self.now = new -- all at once
	table.sort(changed)
	return changed
end

return Live
