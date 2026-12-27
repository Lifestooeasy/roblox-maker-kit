--!strict
-- MemoryStore.luau: a store that forgets everything when the server stops: for tests and for Studio, where no real save should ever be touched.
-- As strict as the real one: what a data store cannot keep is an error here too.
export type Memory = { read: (key: string) -> any, write: (key: string, saved: any) -> (), kept: { [string]: any }, down: boolean }

local function keep(value: any, at: string): any
	local kind = type(value)
	if kind == "number" then
		if value ~= value or math.abs(value) == math.huge then
			error(`{at}: not a finite number`, 0)
		end
		return value
	elseif kind == "string" or kind == "boolean" then
		return value
	elseif kind ~= "table" then
		error(`{at}: a {typeof(value)} cannot be saved`, 0)
	end
	local out, list, words = {}, 0, 0
	for key, one in value do
		list += if type(key) == "number" then 1 else 0
		words += if type(key) == "string" then 1 else 0
		out[key] = keep(one, `{at}.{tostring(key)}`)
	end
	if (list > 0 and words > 0) or list ~= #value then
		error(`{at}: a table is either a list without gaps or has only text as keys`, 0)
	end
	return out
end

return {
	new = function(): Memory
		local memory = { kept = {}, down = false } :: Memory -- down = true: as in an outage
		function memory.read(key: string): any
			if memory.down then
				error("the store does not answer", 0)
			end
			local saved = memory.kept[key]
			return if saved == nil then nil else keep(saved, key)
		end
		function memory.write(key: string, saved: any)
			if memory.down then
				error("the store does not answer", 0)
			end
			memory.kept[key] = keep(saved, key)
		end
		return memory
	end,
}
