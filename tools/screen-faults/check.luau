-- check.luau: looks for faults on every screen of a scene file (see ../dry-look), without Studio.
--   lune run check SCENES.luau [--size phone,smallphone,computer] [--scene a,b]
-- The last line says how many; the exit code is 1 when there is any. A scene file may list `ignore = { "part of a path" }`.
local process = require("@lune/process")
local Stage = require("../dry-look/stage")
local faults = require("./faults")

local file, sizes, only = nil, "phone,smallphone,computer", nil
local i = 1
while i <= #process.args do
	local a = process.args[i]
	if a == "--size" or a == "--scene" then
		if a == "--size" then
			sizes = process.args[i + 1]
		else
			only = process.args[i + 1]
		end
		i += 2
	else
		file = a
		i += 1
	end
end
if not file then
	print("lune run check SCENES.luau [--size phone,smallphone,computer] [--scene a,b]")
	process.exit(2)
end

local spec = Stage.load(file)
local bad = 0
for _, scene in if only then string.split(only, ",") else Stage.names(spec) do
	for _, size in string.split(sizes, ",") do
		local play = Stage.open(file, scene, size)
		play.step(1)
		for _, e in play.errors do
			print(`{scene} {size}: ERROR {e}`)
			bad += 1
		end
		for _, one in faults(play.items(), play.device) do
			local ignored = false
			for _, part in spec.ignore or {} do
				ignored = ignored or string.find(one.path, part, 1, true) ~= nil
			end
			if not ignored then
				print(`{scene} {size}: [{one.kind}] {one.path}: {one.text}`)
				bad += 1
			end
		end
	end
end
print(`{bad} faults`)
process.exit(if bad > 0 then 1 else 0)
