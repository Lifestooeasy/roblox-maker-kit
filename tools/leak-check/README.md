# leak-check

Run it on a folder before you publish it. It looks for things that should stay private.
Plain Python, no packages.

```
python3 leak_check.py path/to/folder
python3 leak_check.py path/to/folder --private-list ~/private-words.txt
python3 -m unittest tests.test_leak_check      # from this folder
```

| Exit | Means |
|---|---|
| 0 | clean |
| 1 | something found |
| 2 | it could not look (missing folder or list, unreadable file). Not the same as clean |

## Files
- `leak_check.py`: the check. Start here.
- `tests/test_leak_check.py`: plants one find of each kind and proves it is found.

## What it finds
| Kind | What |
|---|---|
| `github-token`, `aws-key`, `google-key`, `slack-token`, `openai-key`, `anthropic-key` | keys with a known shape |
| `roblox-cookie`, `roblox-api-key` | the sign-in cookie; an API key next to its name |
| `private-key` | the first line of a private key block |
| `password` | a password, secret or token written into an assignment |
| `long-random` | 32 or more mixed characters that look random |
| `email`, `home-folder` | mail addresses; home folders with a user name (macOS, Linux, Windows) |
| `roblox-id` | a number of 8 to 19 digits (dates written as 8 digits hit too) |
| `private-word` | a word from your own list |

It reads every file, the names of files and folders, and text inside pictures and other binaries
(EXIF, UTF-16, packed PNG text, PDF, zip, gzip, LZ4 parts of `.rbxl`/`.rbxm`).
Finds are masked in the output.

## Your private list
Your names, your game's name, your machine's name: one per line, `#` for a comment.
Keep the file **outside** the repo (the check refuses one inside). Pass `--private-list FILE` or set `LEAK_LIST`.
Words of 4 letters or more also match inside other words.

## Allow file
For finds you want to keep. One per line, and every line needs a reason:

```
# path pattern | kind      | id         | why
docs/*.md      | email     | 1a2b3c4d5e | the public support address
data/dates.txt | roblox-id | *          | dates, not ids
```

The `id` is printed with each find. `*` allows every find of that kind in those files.
The file is `.leakallow` in the checked folder, or `--allow FILE`.
An id is a short hash: do not put ids of private words into a public allow file.

## Limits
- A clean result is not a proof. Look at pictures yourself: it reads no text that is drawn in them.
- The `.git` folder is skipped. Check old commits and author addresses separately.
- Newer Roblox binary files use a packing it cannot open (exit 2). Save as `.rbxlx` or `.rbxmx`.
- Numbers stored as binary in a `.rbxl` are not seen.
