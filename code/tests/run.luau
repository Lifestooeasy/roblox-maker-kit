-- lune run tests/run [word]     runs every *.spec.luau below this folder's parent, or only those with the word in their path.
-- Start it from the folder that holds `tests`. A folder with a project of its own (default.project.json) is left out: it has its own tests.
local fs = require("@lune/fs")
local process = require("@lune/process")

local SKIP = { build = true, Packages = true, node_modules = true }
local found: { string } = {}
local function look(folder: string)
	for _, name in fs.readDir(if folder == "" then "." else folder) do
		local path = folder .. name
		if fs.isDir(path) then
			if not SKIP[name] and string.sub(name, 1, 1) ~= "." and not fs.isFile(path .. "/default.project.json") then
				look(path .. "/")
			end
		elseif string.match(name, "%.spec%.luau$") then
			table.insert(found, path)
		end
	end
end
look("")
table.sort(found)

local word, bad, ran = process.args[1], 0, 0
for _, path in found do
	if not word or string.find(path, word, 1, true) then
		print(path)
		ran += 1
		bad += (require("../" .. string.gsub(path, "%.luau$", "")) :: any)()
	end
end
if ran == 0 then
	print("no spec found")
end
process.exit(if bad > 0 or ran == 0 then 1 else 0)
