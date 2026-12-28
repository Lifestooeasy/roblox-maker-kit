-- look.luau: draws the screens of a scene file, one HTML file for each scene and device.
--   lune run look SCENES.luau [--scene a,b] [--size phone,computer] [--clip SECONDS] [--fps 12] [--out FOLDER]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Stage = require("./stage")
local page = require("./page")

local file, options = nil, { scene = nil, size = "phone,computer", clip = "0", fps = "12", out = "build/look" }
local i = 1
while i <= #process.args do
	local a = process.args[i]
	local key = string.match(a, "^%-%-(%a+)$")
	if key then
		assert(options[key] ~= nil or key == "scene", `unknown option {a}`)
		options[key] = process.args[i + 1]
		i += 2
	else
		file = a
		i += 1
	end
end
if not file then
	print("lune run look SCENES.luau [--scene a,b] [--size phone,computer] [--clip SECONDS] [--fps 12] [--out FOLDER]")
	process.exit(2)
end

local spec, folder = Stage.load(file)
local pictures = {}
for id, path in spec.pictures or {} do
	local bytes = fs.readFile(folder .. path)
	local kind = if string.match(path, "%.jpe?g$") then "jpeg" elseif string.match(path, "%.webp$") then "webp" else "png"
	pictures[id] = `data:image/{kind};base64,` .. buffer.tostring(require("./base64")(bytes))
end

local out, fps, seconds = options.out :: string, tonumber(options.fps) or 12, tonumber(options.clip) or 0
fs.writeDir(out)
local bad, made = 0, {}
for _, scene in if options.scene then string.split(options.scene, ",") else Stage.names(spec) do
	for _, size in string.split(options.size :: string, ",") do
		local play
		local frames = {}
		if seconds > 0 then
			-- a clip begins before the scene acts, so that what moves is seen moving
			play = Stage.open(file, nil, size)
			table.insert(frames, play.items())
			local act = spec.scenes and spec.scenes[scene]
			if act then
				local player = play.world.player
				play.world.spawn("client", act, play.world, player.PlayerGui)
			end
			for _ = 1, math.floor(seconds * fps) do
				play.step(1 / fps)
				table.insert(frames, play.items())
			end
		else
			play = Stage.open(file, scene, size)
			play.step(1) -- everything has arrived
			table.insert(frames, play.items())
		end
		for _, e in play.errors do
			print(`{scene} {size}: ERROR {e}`)
			bad += 1
		end
		local name = `{out}/{scene}-{size}{if seconds > 0 then "-clip" else ""}.html`
		fs.writeFile(name, page(`{scene} {size}`, play.device, frames, pictures, fps))
		table.insert(made, { html = name, w = play.device.w, h = play.device.h, frames = #frames, fps = fps })
		print(name)
	end
end
fs.writeFile(`{out}/made.json`, serde.encode("json", made))
process.exit(if bad > 0 then 1 else 0)
