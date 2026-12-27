# Traps when an agent drives Roblox Studio

For driving Studio over its MCP server (the connection that lets an agent read and change an open place).
Roblox changes this often: check the tool list your Studio offers. The traps come from making our own games, on a Mac.

## Set up
- Turn it on in Studio: Assistant, `...`, Manage MCP Servers.
- Connect only clients you trust. They can read and change the open place.
- With several windows open, every call must say which one (`studio_id`). List the windows first.

## Your files are the truth
If you sync code with Rojo:
- Edit scripts on disk. Use MCP to look, test and read the output.
- A script changed through MCP exists only in Studio. Copy it to disk at once, or it is lost.
- Never sync an old folder over a place that is ahead of it.
- One Rojo port per window, or a window gets the wrong project.

## Measure, then look
| Trap | Do instead |
|---|---|
| Judging UI layout from a screenshot description | print `Size`, `AbsoluteSize` and `AbsolutePosition` with Luau |
| Two buttons with the same scale but different pixel size | look for `UISizeConstraint`, `UIPadding`, `UIListLayout`, and the parent's size |
| A fix that works at one size only | shrink a high parent for a moment, measure again, restore it |
| Changing the wrong tree | `StarterGui` and the running `PlayerGui` are separate: say which one you edit |
| Trusting a `require` from the command bar or an MCP call: it gets its own fresh copy of the module, not the running one | read attributes, or call remotes |
| Fixing in Studio and forgetting | save the place, and fix the script that builds the UI |
| Every screenshot staying in the agent's context | take them with a script and judge them elsewhere: [studio-kit](studio-kit/), [picture-judge](picture-judge/) |

## While it runs
- Keep the display awake (`caffeinate -d -i -u`). A sleeping display stops drawing, and Studio calls can hang.
- Device simulation works in Edit only. Stop Play before switching the device.
- Turn orientation on phones and tablets only, and check the viewport size afterwards.
- Opening Studio while somebody plays Roblox on the same Mac can make shapes built at run time vanish in the running game. Rejoining helps. It is not your code.

## Several agents, one machine
- Give each agent its own window, opened on a built copy of the place (`-localPlaceFile FILE -task EditFile`), never the live one.
- Write down who owns which window: a small file with the process id, the start time and the place file.
- Close only your own process, after checking that the id still means the same program. Never close by name.
- Studio may ignore a polite stop. In our test it took a forced kill. Only do that to a throwaway copy.
- Limit how many windows run at once. Four was our limit on one Mac.
- Studio takes the keyboard when it starts, even when opened in the background (`open -g -n`). Keys typed at that moment land in Studio.
- Starting the program file directly kept it in front far longer than `open -g` in our test.
- Starting it hidden (`open -j`) crashed it on Play once.
- Agent windows make noise. Mute the built copy.

## Before you trust a result
- A passing check must be able to fail. Break something on purpose once.
- For money, saves and random rewards, check on the server and on the client.
- An agent connection does not replace server checks on what players send.
