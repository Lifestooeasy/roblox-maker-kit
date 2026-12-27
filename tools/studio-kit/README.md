# studio-kit

A script that drives Roblox Studio for you: it sets the device, frames the camera, checks the screen with numbers
and takes the pictures. One command for a whole list of shots, and no model tokens.

```
python3 kit/shots.py examples/smoke_empty_place.json --dry-run    # show the plan, no Studio needed
python3 kit/shots.py examples/smoke_empty_place.json              # run it
bash run_tests.sh                                                 # offline tests: lune, python3, Pillow
```

Begin with an **empty** place (File > New) and the example above. It plants five faults in a test screen;
the check should name them. Then write your own shot list: the format is at the top of `kit/shots.py`.

## Files
- `kit/shots.py`: runs a shot list and writes `manifest.json`. Start here.
- `kit/mcp_client.py`: talks to Studio's MCP server.
- `kit/luau_ops.py`: builds the Luau that runs in Studio.
- `luau/ops/`: camera framing, device and orientation, screen checks.
- `luau/frame.luau`, `luau/gui_checks.luau`: the maths behind framing and checks. `luau/prelude.luau`: shared helpers.
- `hooks/screenshot_offload.py`: saves a screenshot to a file and keeps it out of the agent's context.
- `hooks/context_watch.py`: warns when a session has grown large.
- `examples/smoke_empty_place.json`: the first run.
- `run_tests.sh`, `tests/`: the tests, against a fake Studio. `rokit.toml`: tool versions.

## Needs
Studio with its MCP server turned on, Python 3, Pillow for crops. The path to the server is the Mac one;
set `STUDIO_MCP_CMD` for another (on Windows Roblox names `%LOCALAPPDATA%\Roblox\mcp.bat`; not tried by us).

## Good to know
- It never saves or publishes. It runs the Luau that your shot list holds, so read a list before you run it.
- Use a throwaway place. If a playtest is running in that window, the script stops it first.
- The tests use a fake Studio. Compare the first numbers with one screenshot before you trust them.
- Keep the display awake while it runs. More traps: [../studio-tips.md](../studio-tips.md).
- Judge the pictures with [../picture-judge](../picture-judge/).

## Turning the hooks on
In your project's `.claude/settings.json`:

```json
{
  "hooks": {
    "PostToolUse": [
      { "matcher": "mcp__Roblox_Studio__screen_capture", "hooks": [{ "type": "command", "command": "python3 \"$CLAUDE_PROJECT_DIR/tools/studio-kit/hooks/screenshot_offload.py\"" }] }
    ],
    "PostToolBatch": [
      { "hooks": [{ "type": "command", "command": "python3 \"$CLAUDE_PROJECT_DIR/tools/studio-kit/hooks/context_watch.py\"" }] }
    ]
  }
}
```
