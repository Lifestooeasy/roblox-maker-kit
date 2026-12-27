# Writing lines

Many players are young, on a phone, and want to play. They read one short box. They skip a wall of text.

## Rules

1. **One thought per box.**
2. **Short.** A good limit: 3 rows of about 30 characters. Fewer is better.
3. **Few boxes.** At most 6 in one talk. 2 or 3 is normal.
4. **Easy words.** Write for a nine-year-old. No idioms: they are hard for children and for translation.
5. **Say the thing to do last**, and highlight it.
6. **A voice per character.** Cover the name. You should still know who speaks. Use the [voice sheet](voice-sheet.md).
7. **Let them change.** A second meeting gets a different line. So does winning and losing.
8. **Never scold.** After a loss, offer a next step.

## Before and after

| Before | After |
|---|---|
| "Greetings, brave traveller! I have been waiting a very long time for someone like you to arrive in our humble village." | "Oh! A new face." |
| "You may now proceed to the bakery, where you can obtain bread which will restore your energy." | "Hungry? / The bakery is by the well." |
| "Unfortunately you did not succeed. Please make another attempt." | "So close! / Once more?" |

(`/` marks a new row.)

## Scenes a helper character needs

| Scene | When | Example |
|---|---|---|
| greet | First meeting | "A visitor! Do you like soup?" |
| again | Every later visit | "Back for soup?" |
| accept | Player says yes | "Great. Three onions, please." |
| later | Player says no | "The pot will wait." |
| win | Job done, with the number if there is one | "{count} onions! You star." |
| lose | Job failed | "Onions are sneaky. Again?" |
| after | Everything done | "Soup smells good, hm?" |

## Choices

- One or two words: "Yes", "Later", "Again".
- Always give a way out.
- The same word means the same thing everywhere.

## Checking lines

Let a script check what eyes miss. Run it every time lines change:

- length of rows and number of boxes,
- every needed scene is there,
- the highlighted words appear in their box,
- words you do not allow,
- placeholders like `{count}` are spelled right.

The [format page](format.md) has a small checker. Then **read the lines once in the game**, on a phone. A check cannot tell if a line is funny.

If an AI model writes lines: give it the format, the voice sheet and one finished file as a sample. Run the checker, hand back only the failing lines with "fix only these", and stop after two rounds. Fix the rest yourself.

## Also

- Text that players type themselves (pet names, signs) must go through [text filtering](https://create.roblox.com/docs/ui/text-filtering) before others see it.
- For translation, turn on [localization](https://create.roblox.com/docs/production/localization). Leave room: other languages are often longer.
