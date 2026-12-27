# Music

Music sets the mood of a place. It is the last thing to add and the first thing a player mutes, so keep it simple.

## Three ways to get it

| Way | Good | Bad |
|---|---|---|
| Roblox library (Creator Store) | Fast, professional, allowed inside Roblox | Other games use the same tracks. Check the [current terms](https://create.roblox.com/docs/audio) |
| Make it with code (chiptune) | The tune is yours, loops are exact | Sounds "8-bit". A good melody is the hard part. Start with [make_loop.py](make_loop.py) |
| AI music model on your own computer | Richer sound | Check the licence **and** what it was trained on. Loop points need editing |

One open model with an MIT licence is [ACE-Step](https://github.com/ACE-Step/ACE-Step-1.5). Its authors also warn that output may infringe by accident, and what it was trained on is their own claim. We have **not tried it**.

## How many tracks

A small game needs only: one calm loop for the lobby, one livelier loop for playing, and a short "win" and "lose" tune (2 to 5 seconds, called a sting). Add a loop per world later.

One idea that costs nothing (our opinion): use the same three rising notes at the start of every sting, so they all sound like one game.

## Making them fit together

- **Fit the sound effects.** If your "collect" sound has a pitch, write the music in a key that contains that note, or they will sound sour together.
- **Leave room.** Keep the music's melody out of the pitch range of the sound you hear most.
- **Phones have tiny speakers** and lose the low notes. Listen on a phone. A bass line alone will be silent there.
- **Change softly.** Fade from one loop to the next over about 1 second.

## Loudness

Make all music files equally loud before uploading, or you will fix volumes by hand forever. Loudness is measured in LUFS. We aim for **-16 LUFS** with peaks at or below -1 dB (our own target, not a Roblox rule). With [ffmpeg](https://ffmpeg.org/) installed:

```
ffmpeg -i song.wav -af loudnorm=print_format=json -f null -
```

Look at `input_i` (loudness) and `input_tp` (peak). Very short sounds (under half a second) give no useful number.

## Loops without a click

- Make the file a whole number of bars, with no silence at the end.
- Upload **OGG** (or WAV), not MP3: MP3 adds a tiny silence, so every repeat clicks ([Roblox staff tutorial](https://devforum.roblox.com/t/creating-perfect-audio-loops/2849057)).
- Test one repeat in Studio with your ears before you make ten tracks.

## Uploading

From the [audio asset docs](https://create.roblox.com/docs/audio/assets), when we read them:

- MP3, OGG, WAV or FLAC; under 20 MB and 7 minutes; at most 48 kHz.
- A limit of free uploads per 30 days: much higher if your account is ID verified (2,000 against 100).
- Every file is moderated, and you must have the rights to it.
- Audio is private at first. In the Creator Dashboard, give your experience permission to use it, or other people hear nothing.

## Playing and switching loops

In a `LocalScript`, with the audio objects from [sound.md](sound.md). Not run in a game as written here.

```lua
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local output = Instance.new("AudioDeviceOutput")
output.Parent = SoundService

local function makeLoop(assetId: string)
	local player = Instance.new("AudioPlayer")
	player.Asset = assetId
	player.Looping = true
	player.Volume = 0
	player.Parent = SoundService

	local wire = Instance.new("Wire")
	wire.SourceInstance = player
	wire.TargetInstance = output
	wire.Parent = player
	return player
end

local function fade(player: AudioPlayer, volume: number, seconds: number)
	TweenService:Create(player, TweenInfo.new(seconds), { Volume = volume }):Play()
end

local current: AudioPlayer? = nil

local function switchTo(player: AudioPlayer)
	if player == current then
		return
	end
	if current then
		fade(current, 0, 1)
	end
	current = player
	player:Play()
	fade(player, 0.3, 1)
end

local lobby = makeLoop("rbxassetid://YOUR_AUDIO_ID")
switchTo(lobby)
```

**Ducking** means turning the music down for a moment so something else is heard. Values we use: half volume while a sound effect plays (down in 0.03 s, hold 0.3 s, back in 0.4 s), a quarter under a win tune, about 0.7 while a character talks.
