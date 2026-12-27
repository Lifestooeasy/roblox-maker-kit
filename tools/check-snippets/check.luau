-- lune run tools/check-snippets/check [folder]     compiles every ```lua / ```luau block of every guide, and every .luau file. Exit 1 if one does not compile.
-- It proves that the code can be read by Luau, not that it does the right thing in Roblox.
local fs, luau, process = require("@lune/fs"), require("@lune/luau"), require("@lune/process")
local root = process.args[1] or "."
local bad, blocks, files = 0, 0, 0
local SKIP = { [".git"] = true, build = true, out = true, node_modules = true, __pycache__ = true }

local function compile(where: string, code: string)
	local ok, why = pcall(luau.compile, code)
	if not ok and not pcall(luau.compile, "return " .. code) and not pcall(luau.compile, "local _ = {" .. code .. "}") then -- a snippet may be only a value, or rows of a table
		bad += 1
		print(`{where}: {string.sub(string.gsub(tostring(why), "\n", " "), 1, 160)}`)
	end
end

local function guide(path: string)
	local at, open, from, code = 0, false, 0, {}
	for line in string.gmatch(fs.readFile(path) .. "\n", "(.-)\r?\n") do
		at += 1
		if not open and (string.match(line, "^%s*```luau%s*$") or string.match(line, "^%s*```lua%s*$")) then
			open, from, code = true, at, {}
		elseif open and string.match(line, "^%s*```%s*$") then
			open = false
			blocks += 1
			compile(`{path}:{from}`, table.concat(code, "\n"))
		elseif open then
			table.insert(code, line)
		end
	end
end

local function walk(folder: string)
	for _, name in fs.readDir(folder) do
		local path = `{folder}/{name}`
		if fs.isDir(path) then
			if not SKIP[name] then
				walk(path)
			end
		elseif string.match(name, "%.md$") then
			guide(path)
		elseif string.match(name, "%.luau?$") then
			files += 1
			compile(path, fs.readFile(path))
		end
	end
end
walk(root)
print(`{blocks} blocks in guides and {files} files: {bad} do not compile`)
process.exit(if bad > 0 then 1 else 0)
