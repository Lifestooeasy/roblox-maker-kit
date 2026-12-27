# agent-hooks

Small guards for an agent that starts other agents (Claude Code). Node, no packages.
They answer three costs: briefs without a model or limit, agents that run for hundreds of calls,
and agents that spend their first calls looking for files.

A "lane" in the messages is one sub-agent with its job; the "lead" is the session that started it.

## Files
- `brief-gate.mjs`: refuses to start a sub-agent whose brief lacks a model, a call cap, a context pack or (for writers) a closing command.
- `call-cap.mjs`: counts each sub-agent's tool calls and stops it at its cap. The main session is never counted.
- `pack.mjs`: builds a context pack, one file with the parts a sub-agent needs.

Begin with `pack.mjs`: it works alone, without any setup.

```
node pack.mjs --goal "Fix the shop button" --out pack.md src/Shop.luau src/Ui.luau:10-80
node brief-gate.mjs brief.md --type code-lane --model sonnet    # check a brief before you send it
node call-cap.mjs show                                          # who has used how much
node call-cap.mjs grant AGENT_ID 40                             # raise one cap
```

## Turning the hooks on
Put this in your project's `.claude/settings.json`, with the path to where you copied the files:

```json
{
  "hooks": {
    "PreToolUse": [
      { "matcher": "Agent|Task", "hooks": [{ "type": "command", "command": "node \"$CLAUDE_PROJECT_DIR/tools/agent-hooks/brief-gate.mjs\"" }] },
      { "matcher": "*", "hooks": [{ "type": "command", "command": "node \"$CLAUDE_PROJECT_DIR/tools/agent-hooks/call-cap.mjs\"" }] }
    ]
  }
}
```

`AGENT_HOOKS=0` turns both off. The settings (cap sizes and so on) are listed at the top of each file.

## Traps
- `call-cap.mjs` finds the brief in the sub-agent's log. If your version stores logs elsewhere, the default cap (150) applies.
- The messages the scripts print use `hooks/...` in their usage lines: use your own path.
- A broken `call-cap.mjs` lets everything through on purpose, so test it once after setup.
