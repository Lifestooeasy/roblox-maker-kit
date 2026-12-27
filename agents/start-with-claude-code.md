# Your first day with Claude Code and Roblox

**Good for:** somebody who has never let an agent build anything. At the end of the day a small thing of yours runs in Roblox Studio.

[Claude Code](https://code.claude.com/docs/en/overview) is an agent that works on your computer: it reads and writes files, runs commands, and can look into Roblox Studio. You say what you want in plain words. Other agents work in a similar way; the steps below are for this one.

Commands and menus change. The steps were checked in December 2026. If something looks different, follow the linked page.

## 1. What you need

| Thing | Where | Costs |
|---|---|---|
| A Roblox account and Roblox Studio (Windows or Mac) | [create.roblox.com](https://create.roblox.com/docs/studio/setup) | free |
| A Claude plan that includes Claude Code (Pro or higher), or an API account | [claude.com/pricing](https://claude.com/pricing) | paid. The free plan does not include it |
| Git, the program that remembers every version of your files | [git-scm.com](https://git-scm.com/downloads) | free |

Begin with the smallest plan. You see soon enough whether you need more.

## 2. Install

Open a terminal (Mac: the app "Terminal". Windows: "PowerShell"). Never used one? [Terminal guide](https://code.claude.com/docs/en/terminal-guide). Prefer windows and buttons? There is a [desktop app](https://code.claude.com/docs/en/desktop-quickstart).

**Mac, Linux, WSL**
```sh
curl -fsSL https://claude.ai/install.sh | bash
```

**Windows PowerShell**
```powershell
irm https://claude.ai/install.ps1 | iex
```

Open a **new** terminal and look:
```sh
claude --version
```

A number appears? Done. If not: [help with installing](https://code.claude.com/docs/en/troubleshoot-install). All ways to install: [setup](https://code.claude.com/docs/en/setup).

A line that loads a program from the internet and runs it at once deserves a look at the address. Take it from the maker's page, not from a video or a forum.

## 3. A folder for your game

```sh
mkdir my-first-game
cd my-first-game
git init
claude
```

The first start opens the browser to sign in. After that you can type in plain words. Always start `claude` **inside the game's folder**: that is the place it works in. Never in your home folder.

Git writes a name and an e-mail address into every commit, and both become public if the folder ever does. So set them once, with a name you do not mind showing and the [no-reply address](https://docs.github.com/en/account-and-profile/setting-up-and-managing-your-personal-account-on-github/managing-email-preferences/setting-your-commit-email-address) that GitHub gives you:
```sh
git config --global user.name "YOUR_NICKNAME"
git config --global user.email "YOUR_NOREPLY_ADDRESS"
```

Good to know from the first minute:

| Key or command | What it does |
|---|---|
| `Esc` | Stop, at once |
| `Shift+Tab` | Changes how often it asks you. **Manual** asks before every change; **auto** works on alone and stops at risky things. [All modes](https://code.claude.com/docs/en/permission-modes) |
| `/rewind` | Back to an earlier point, chat and files |
| `/clear` | New topic, empty chat. Saves money |
| `/usage` | What you have used |
| `/exit` | Leave. `claude --continue` takes the last chat up again |

For the first day take **Manual** and read what it asks. You learn a lot that way. Stay away from the mode that skips all questions (`bypassPermissions`).

## 4. Connect Roblox Studio

Then the agent can look into your open place, build in it, start the game and read the errors.

1. In Studio open any place, for example a new Baseplate.
2. Open **Assistant**, there `...`, then **Manage MCP Servers**.
3. Switch on **Enable Studio as MCP server**.
4. In the same settings, under **Quick connect**, switch on **Claude Code**. Not in the list? Install it first, then start Studio again.
5. End `claude` and start it again in your folder. Type `/mcp`: Roblox Studio should be in the list.

The page with today's steps: [Studio MCP server](https://create.roblox.com/docs/studio/mcp). "MCP" is only the name of the plug between an agent and a program.

**Know what you switch on:** whoever is connected can read and change every place you can open in Studio, not just the one on the screen. Connect only programs you trust. For the first days, work in a **new, empty place**.

Try it:

> Look at the place that is open in Roblox Studio. Tell me in three sentences what is in it. Change nothing.

## 5. The rules of the house: CLAUDE.md

A file named `CLAUDE.md` in your folder is read at the start of every chat. Without it you explain everything again each day. Copy [templates/CLAUDE.template.md](templates/CLAUDE.template.md) and fill in the blanks, or start with this:

```markdown
# My first game
A Roblox game for phones: you catch falling stars and get coins.
I am a beginner. Explain in short, plain words. One step at a time.

- Scripts are Luau. Prices and speeds stand in ONE file, Config.
- The server decides about coins. The player's device only asks.
- Look Roblox things up in the docs (create.roblox.com/docs) instead of trusting your memory.
- Never publish, never spend Robux or money, never delete without asking me.
- After each step: say how I can try it, and commit.
```

Keep it short; every line is read, and paid for, at each step. In a folder that already has code, `/init` writes a first version for you. Then remove half of it.

## 6. The first request

A good first request is **small**, says **what the player sees**, and **how you will know that it works**:

> Build in the open place: every 2 seconds a yellow star falls from the sky somewhere on the ground. When a player touches it, it is gone and the player has 1 coin more. The coins stand in the player list at the top right. First tell me your plan in five lines. When I say yes, build it, start the game, and check that there are no errors.

Then press Play yourself and catch stars.

| Too big or too vague | Better |
|---|---|
| "Make me a game like the big ones" | "Stars fall, I catch them, I get coins" |
| "Make it better" | "Catching feels dull. Add a sound and a small burst of light" |
| "It does not work" | "I touched the star, it stayed. The output says: ..." (paste the red lines) |
| Five wishes at once | One wish, try it, next wish |

Go on in this way: one upgrade that costs coins. Then saving. Then a second kind of star. What makes it a *game* is in [../design](../design).

## 7. Keep every step

After each step that works:

> Commit this with a short message.

A commit is a point you can always go back to. Before each bigger change, too.

**Important:** git keeps what lies in your **folder**. What the agent builds straight into Studio lies in the **place**. Save the place as well (File, Save to File), and give the older copy a number.

As soon as you have more than a few scripts, turn it around: the scripts live as files in your folder, and a tool called [Rojo](https://rojo.space/docs/v7/) copies them into Studio. Then git keeps everything, and several agents can work at once. Say:

> Set this project up with Rojo. Move the scripts from the open place into files, show me how to start the sync, and explain each step.

From then on: change scripts only as files. A script changed in Studio is overwritten at the next sync. More traps: [../tools/studio-tips.md](../tools/studio-tips.md).

## 8. The end of the day

> Write into NOTES.md: what works, what does not, what we do next. At most 15 lines. Then commit.

Tomorrow you begin with: *"Read NOTES.md and go on."*

To have a copy outside your computer, let it make a **private** repository on [GitHub](https://github.com). Before you ever make something public: [safety.md](safety.md).

## Traps of the first week

- **It says "done", but it is not.** Agents like to report success. Try it yourself, or say: "Show me how you checked."
- **It uses old Roblox ways.** Say: "Look up in the Roblox docs how this is done today." Studio's connection also offers guides made for agents (`list_roblox_skills`, `get_best_practices`).
- **The same mistake for the third time.** Stop. `/clear`, then describe the problem anew, with the red lines and what you already tried. A fresh chat often sees it at once.
- **The chat gets long and strange.** Let it write the notes, then `/clear`.
- **You say yes without reading.** Then rather let it work in auto mode and look at the result, but only in a place that holds nothing you would miss.
- **You build for two weeks and show nobody.** Let a friend play on day two.

## And then

| When | Read |
|---|---|
| You use up your plan too fast | [saving-cost.md](saving-cost.md) |
| You want to build something bigger | [quick-and-dirty.md](quick-and-dirty.md) |
| You want several agents at once | [dispatching.md](dispatching.md) |
| Before the first publish | [testing-and-review.md](testing-and-review.md), [safety.md](safety.md) |
