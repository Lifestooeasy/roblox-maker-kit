-- check.luau: presses every button of every scene (see ../dry-look), without Studio.
--   lune run check SCENES.luau [--size phone,computer] [--scene a,b] [--strangers 10] [--taps 30]
-- The last line says how many buttons and how many faults; the exit code is 1 when there is a fault, or no button at all.
-- A scene file may list `ignore = { "part of a path" }` and `counts = { coins = function(world) return 0 end }`.
local process = require("@lune/process")
local Stage = require("../dry-look/stage")
local Press = require("./press")

local file, ask = nil, { size = "phone,computer", strangers = "10", taps = "30" } :: any
local i = 1
while i <= #process.args do
	local key = string.match(process.args[i], "^%-%-(%a+)$")
	if key then
		ask[key] = process.args[i + 1]
		i += 2
	else
		file = process.args[i]
		i += 1
	end
end
if not file then
	print("lune run check SCENES.luau [--size phone,computer] [--scene a,b] [--strangers 10] [--taps 30]")
	process.exit(2)
end

local spec = Stage.load(file)
local pressed, faults, off = 0, 0, 0
local function say(where: string, kind: string, text: string)
	for _, part in spec.ignore or {} do
		if string.find(where, part, 1, true) then
			return
		end
	end
	faults += 1
	print(`{where}: [{kind}] {text}`)
end
for _, scene in if ask.scene then string.split(ask.scene, ",") else Stage.names(spec) do
	for _, size in string.split(ask.size, ",") do
		local function open()
			local play = Stage.open(file, scene, size)
			play.step(1)
			return play
		end
		for _, one in Press.buttons(open()) do
			if one.off then
				off += 1
			elseif not one.inner and not one.behind and not one.back then
				pressed += 1
				for _, found in Press.one(open, one.path, spec) do
					say(`{scene} {size} {one.path}`, found.kind, found.text)
				end
			end
		end
		for seed = 1, tonumber(ask.strangers) :: number do
			for _, found in Press.stranger(open, seed, tonumber(ask.taps) :: number) do
				say(`{scene} {size} stranger {seed}`, found.kind, found.text)
			end
		end
	end
end
print(`{pressed} buttons pressed, {off} switched off, {faults} faults`)
if faults > 0 or pressed == 0 then
	process.exit(1)
end
