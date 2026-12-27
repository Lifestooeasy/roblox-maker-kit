# Sound

Sound tells the player that something worked. A small set, used the same way every time, is enough.

## The starter set

| Role | Character | Length (about) |
|---|---|---|
| Button click | Tiny, soft | 0.1 s |
| Pop / collect | Round, friendly, fine to hear often | under 1 s |
| Coin | Bright | 1 to 2 s |
| Window opens | Short whoosh | 0.5 s |
| Crack / break | Crunchy | 1 s |
| Rare prize | Rising sparkle or fanfare | 1 to 2 s |
| Fail | Funny, not harsh | under 1 s |
| Ambience per area | Quiet loop (birds, water, crowd) | 15 to 40 s |

## Where to get them

- Search the Creator Store's audio. Prefer sounds published by Roblox or by its licensed libraries.
- Avoid random user uploads of sounds from known games or shows. They are copyright risks.
- Your own: simple blips can be made with code or a free synth. Then the rights are yours.
- Write down for every sound: role, id (`YOUR_AUDIO_ID`), publisher, licence.

## Playing a sound

New projects can use the audio objects: `AudioPlayer` → `Wire` → `AudioDeviceOutput` ([guide](https://create.roblox.com/docs/audio/objects)). In a `LocalScript`:

```lua
local SoundService = game:GetService("SoundService")

local output = Instance.new("AudioDeviceOutput")
output.Parent = SoundService

local function makeSound(assetId: string, volume: number)
	local player = Instance.new("AudioPlayer")
	player.Asset = assetId
	player.Volume = volume
	player.Parent = SoundService

	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	return player
end

local pop = makeSound("rbxassetid://YOUR_AUDIO_ID", 0.5)

local function playPop()
	pop.TimePosition = 0
	pop:Play()
end
```

For a sound that comes from a place in the world, wire to an `AudioEmitter` instead.

## Rules of thumb

- A sound heard many times a minute must be short and quiet.
- Change `PlaybackSpeed` a little (0.95 to 1.05) so repeats do not grate.
- Music under effects, never over them. Loops, loudness and fading: [music.md](music.md).
- Many hits in a row? Raise the pitch one note each time and reset when the run ends. It turns noise into a little tune: `player.PlaybackSpeed = 2 ^ (semitones / 12)` with semitones 0, 2, 4, 7, 9, 12.
- Give the player a mute switch for music and for effects.
- The game must work with sound off.

## Traps

- An id that plays for you but not for others. Audio has its own permissions: test in the published game with an account that does not own the game.
- A long tail on a fast tap sound. Listen to 8 taps a second.
- Sounds not loaded yet at the first use. Create them when the game starts.

## Cleaning up voice recordings

From one of our tests with generated voices: if a recording already has little noise, noise removers add almost nothing and can swallow soft syllables. A simple EQ is the safe fix for a dull sound. Always listen to before and after at the same loudness.
