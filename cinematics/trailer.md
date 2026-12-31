# A 20 to 30 second video for your game's page

It should show what the player does. Most people see it without sound, so it must work silent.

## Roblox rules

Read them before filming: [thumbnails and videos](https://create.roblox.com/docs/production/publishing/thumbnails). When we read it:

- Real gameplay only. Nothing that is not in the game, nothing prettier than the game.
- Other camera angles and highlight cuts are fine. Small brightness or contrast changes, your logo, menus and the game's own words on the screen are fine.
- No voice, no narration, no songs with words, no advertising lines ("free", "50% off"), no real-life footage.
- Words over the picture: short, and only about what one does.
- **3 video uploads a month for each game, and a refused one still counts.** Check twice, send once.
- Review can take a while, more than the safety check alone.

The length of 20 to 30 seconds is our choice, not a Roblox rule.

## Learned from a refusal

One of our videos was refused for its quality. Roblox did not say which shot. What we would not do again: a slogan on nearly every shot, all buttons and menus hidden, and scenes of something that was about to leave the game.

**So for the game's page: plain play.** The game's own screen stays visible, a player plays, cuts are allowed, no slogans. Text lines and a fast beat belong in the version for short-video sites.

- Look up how many uploads you have left before you send one.
- A page may hold only one video: the old one has to go before the new one is checked. Do not swap it on the days an ad runs. One check took us more than two days.

## Shot list to fill in

| # | Seconds | Shot | What happens | Your game |
|---|---|---|---|---|
| 1 | 0 to 2 | Close-up | The best moment, already moving. A face if you have one | |
| 2 | 2 to 4 | Follow | The main action, done well | |
| 3 | 4 to 7 | Medium | The reward for that action | |
| 4 | 7 to 10 | Wide | Where you play | |
| 5 | 10 to 13 | Close-up | Something got better, bigger, rarer | |
| 6 | 13 to 16 | Two side by side | Before and after, or small and huge | |
| 7 | 16 to 19 | Wide | Playing together | |
| 8 | 19 to 22 | Slow push in | Something not yet opened or reached | |

Rules of thumb:

- The first 2 seconds decide. No logo, no dark start, no menu.
- Each cut lasts 1.5 to 3 seconds. Something always moves.
- For the game's page: no text of your own, or one short line that says what one does. For other sites: at most three ("Collect", "Build", "Race").
- Music: take it from Roblox's [catalogue](https://create.roblox.com/store/audio). If it is your own, ask Roblox first. No songs with lyrics.
- Cut on the beat. Measure the tempo first; a cut made for another song feels wrong at once.
- End on a question, such as a closed egg or a locked gate.

## Filming in Studio

1. Film the version that players have now.
2. Start a play test. Make the window 16:9, ideally 1920×1080.
3. For free camera angles, press Shift+P in the play test. For repeatable moves, use the [camera path](shots.md#a-camera-path-in-luau).
4. Keep the buttons a player uses. Hide what does not belong: admin and test buttons, other people's names. To hide Roblox's own UI, run this from a `LocalScript` while filming only:

   ```lua
   game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All, false)
   ```

   Keep your game's own screens as they are, with whole words.
5. Record with OBS or your system's screen recorder, at 60 frames a second if your computer holds it, else 30. Do 3 takes of each shot.
6. Cut in any editor.

## Check before upload

Make a sheet with one frame per second and read it like a stranger (needs [ffmpeg](https://ffmpeg.org)):

```sh
ffmpeg -i film.mp4 -vf "fps=1,scale=384:-1,tile=5x6" -frames:v 1 sheet.png
```

- [ ] First frame is bright and clear
- [ ] No test buttons, no window edges, no real names, no cursor
- [ ] No words cut off
- [ ] Watched once without sound, once on a phone
- [ ] Every thing shown exists in the live game
- [ ] You have the right to use every sound
