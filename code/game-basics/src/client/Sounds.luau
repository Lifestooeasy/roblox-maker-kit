--!strict
-- Sounds.luau: music and sounds, each with a volume of its own. On the device.
--   local sounds = Sounds.new({ tap = { asset = "" }, coin = { asset = "", volume = 0.6 } })      asset: "rbxassetid://" and a number; "" = silent
--   sounds.music("")                 the song that goes on and on; another one takes its place
--   sounds.play("tap")
--   sounds.volume("music", 0.5)      0 to 1, from the settings            sounds.volume("sounds", 1)
-- How it hangs together: AudioPlayer -> Fader (music or sounds) -> the loudspeaker. A Wire joins two of them.
local SoundService = game:GetService("SoundService")
local Sounds = {}

export type Sound = { asset: string, volume: number? }

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = from, to, from
end

function Sounds.new(list: { [string]: Sound })
	local out = Instance.new("AudioDeviceOutput")
	out.Name, out.Parent = "Loudspeaker", SoundService
	local fader: { [string]: AudioFader } = {}
	for _, name in { "music", "sounds" } do
		local one = Instance.new("AudioFader")
		one.Name, one.Parent = name, SoundService
		wire(one, out)
		fader[name] = one
	end
	local function player(name: string, sound: Sound, into: AudioFader): AudioPlayer
		local one = Instance.new("AudioPlayer")
		one.Name, one.Volume = name, sound.volume or 1
		if sound.asset ~= "" then
			one.Asset = sound.asset
		end
		one.Parent = into
		wire(one, into)
		return one
	end

	local players: { [string]: AudioPlayer } = {}
	for name, sound in list do
		players[name] = player(name, sound, fader.sounds)
	end
	local song: AudioPlayer? = nil

	local sounds = {}
	function sounds.play(name: string)
		local one = players[name]
		assert(one, `there is no sound "{name}"`)
		if list[name].asset ~= "" then
			one.TimePosition = 0 -- from the beginning, also when it is still playing
			one:Play()
		end
	end
	function sounds.music(asset: string, volume: number?)
		if song then
			song:Destroy()
			song = nil
		end
		if asset ~= "" then
			local new = player("Song", { asset = asset, volume = volume }, fader.music)
			new.Looping = true
			new:Play()
			song = new
		end
	end
	function sounds.volume(name: string, value: number)
		assert(fader[name], `"{name}" is neither music nor sounds`)
		fader[name].Volume = math.clamp(value, 0, 1) ^ 2 -- so that 50 percent sounds like half
	end
	return sounds
end

return Sounds
