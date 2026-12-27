# check-snippets

Compiles every `lua` / `luau` code block in the guides, and every `.luau` file.

```
lune run tools/check-snippets/check            # from the top folder; or give a folder
```

Exit 1 if one does not compile. It proves that Luau can read the code, not that it works in Roblox.

## Files
- `check.luau`: the check.
