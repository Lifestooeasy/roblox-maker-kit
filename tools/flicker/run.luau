-- run.luau: looks for flickering faces in a place or model file, and lifts them.
--   lune run run PLACE.rbxl [--seen 60|150|300]            only looks; exit 1 when it finds any
--   lune run run PLACE.rbxl --fix MENDED.rbxl              writes a mended copy; the file read is not touched
local fs = require("@lune/fs")
local process = require("@lune/process")
local rbx = require("@lune/roblox")
local Fight = require("./fight")

local file, out, seen = nil, nil, 150
local i = 1
while i <= #process.args do
	local a = process.args[i]
	if a == "--fix" then
		out = process.args[i + 1]
		i += 2
	elseif a == "--seen" then
		seen = tonumber(process.args[i + 1]) or 0
		i += 2
	else
		file = a
		i += 1
	end
end
if not file then
	print("lune run run PLACE.rbxl [--seen 60|150|300] [--fix MENDED.rbxl]")
	process.exit(2)
end
assert(out ~= file, "--fix writes a new file: give it another name")

local place = string.match(file, "%.rbxlx?$") ~= nil
local game, roots
if place then
	game = rbx.deserializePlace(fs.readFile(file))
	roots = { game:GetService("Workspace") }
else
	roots = rbx.deserializeModel(fs.readFile(file))
end
local parts = {}
for _, root in roots do
	if root:IsA("BasePart") then
		table.insert(parts, root)
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
end

local found = Fight.find(parts, { seen = seen })
local between = 0
for n, f in found do
	between += if f.between then 1 else 0
	if n <= 25 then
		print(string.format("%7.1f studs2  gap %.3f  %s | %s  at %.0f %.0f %.0f", f.area, f.gap, f.a:GetFullName(), f.b:GetFullName(), f.at.X, f.at.Y, f.at.Z))
	end
end
print(`{#parts} parts looked at, {#found} flickering faces, {between} of them between two models`)
if out then
	local lifted, left = Fight.mend(parts, { seen = seen })
	fs.writeFile(out, if place then rbx.serializePlace(game) else rbx.serializeModel(roots))
	print(`{lifted} faces lifted, {#left} left; written to {out}`)
	process.exit(if #left > 0 then 1 else 0)
end
process.exit(if #found > 0 then 1 else 0)
