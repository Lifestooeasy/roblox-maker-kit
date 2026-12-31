# Roblox maker kit

Everything we learned while making Roblox games with AI agents: guides in plain words, code to copy, and tools that check your work. You do not need to know how to code to begin.

## Start here

**You have never made a game**
1. [agents/start-with-claude-code.md](agents/start-with-claude-code.md): set up the AI helper that writes the code with you.
2. [code/starter-place](code/starter-place/README.md): ten steps from an empty computer to a small game that runs in Roblox Studio.
3. [design/loop.md](design/loop.md) and [design/idea-sheet.md](design/idea-sheet.md): turn your idea into one page.
4. [agents/quick-and-dirty.md](agents/quick-and-dirty.md): build it all roughly, play it, then test and mend once at the end.

**You have a game already**: pick what you need below.

## What is in it

| Folder | For what |
|---|---|
| [design/](design/README.md) | ideas, numbers, the first ten minutes, tutorials that suggest, pacing, systems to pick from, a word list |
| [ui/](ui/README.md) | screens and buttons that work on a phone and answer every tap; twelve looks |
| [icons/](icons/README.md) | 79 ready icons in five styles, on sheets, how to make your own, and a logo |
| [modeling/](modeling/README.md) | getting 3D things: by hand, in code, or made by AI on your own computer; low poly |
| [animation/](animation/README.md) | making things move, with and without uploads |
| [world/](world/README.md) | the place players walk in, and finding its faults |
| [cinematics/](cinematics/README.md) | camera, openings, reward moments, video, sound and music |
| [dialogue/](dialogue/README.md) | what characters say, and how to show it |
| [performance/](performance/README.md) | fast on a cheap phone: detail levels, loading, memory |
| [marketing/](marketing/README.md) | icon and pictures, ads and what they cost, languages, group, merch, launch, the clicks in the Creator Hub |
| [agents/](agents/README.md) | working with AI agents: jobs, safety, templates, and [what really saved money and time](agents/savings.md) |
| [code/](code/README.md) | small pieces of code to copy, each with a test: saves, screens, a guide for new players, requests, languages, crowds, grabbing, building, streets and more |
| [tools/](tools/README.md) | scripts that drive Studio, press every button, run only the tests that matter, check pictures, read where new players stop, check translations, search Roblox's documentation, find secrets before you upload |

## Good to know

- **How sure are we?** Guides say whether a number was measured, comes from a source, or is a guess. The sample code passes its tests outside of Studio; most of it has not been tried inside Studio in this form. If something does not work, the code is as likely to be wrong as you are.
- **Much can be checked without Studio.** [tools/dry-look](tools/dry-look/README.md) draws your screens, [tools/screen-faults](tools/screen-faults/README.md) finds what is covered or too small, [tools/every-button](tools/every-button/README.md) presses everything, [tools/progress-simulator](tools/progress-simulator/README.md) tries your prices.
- **Roblox changes often.** Rules on money, ages and random items above all: look at Roblox's own page before you build on them.
- **Made on a Mac.** Most of it should work on Windows, but nobody has tried.
- **Before you put your own project online**, run `python3 tools/leak-check/leak_check.py YOUR_FOLDER`. It looks for passwords, keys and names.

## Licence

Code: MIT. Guides: CC BY 4.0. See [LICENSE.md](LICENSE.md). Copy it, change it, make games with it. Roblox is a trademark of Roblox Corporation; this kit is not made or checked by them.
