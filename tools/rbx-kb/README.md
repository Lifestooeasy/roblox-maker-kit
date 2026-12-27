# rbxkb: search Roblox's documentation from the terminal

One command gives a short, cited excerpt instead of a whole web page. Useful for you and for an AI helper, which then spends far fewer tokens looking things up. One Python file, standard library only (Python 3.8 or newer, with SQLite full-text search, which the usual installs have).

## Set up

```
bash scripts/fetch.sh     # Roblox's creator-docs, text only (needs git 2.25 or newer)
python3 bin/rbxkb index   # builds the search database
```

The documentation is **Roblox's, not ours**, so it is not in this kit: `fetch.sh` downloads it from [github.com/Roblox/creator-docs](https://github.com/Roblox/creator-docs). Its text is [CC BY 4.0](https://github.com/Roblox/creator-docs/blob/main/LICENSE) and its code samples are under [LICENSE-CODE](https://github.com/Roblox/creator-docs/blob/main/LICENSE-CODE). Name Roblox if you copy from it. Run both commands again now and then to stay up to date.

## Use

```
python3 bin/rbxkb search "UIStroke thickness scaling"
python3 bin/rbxkb search "daily reward" --source wiki      # docs, api, wiki (this kit), gui (catalogue), notes
python3 bin/rbxkb show 123                                 # one section, by the #number from a search
python3 bin/rbxkb api UIListLayout SortOrder               # one property, with warnings such as "deprecated"
python3 bin/rbxkb catalogue && python3 bin/rbxkb index     # a short sheet of all interface classes
```

Your own notes go in `notes/`, one fact per `##` heading; run `index` after. To search other folders, edit `DEFAULT_SOURCES` near the top of `bin/rbxkb`.

To make your AI helper use it, put this in your project's instructions file: "Before searching the web about Roblox, run `python3 PATH/bin/rbxkb search "..."`."

## Tests

```
python3 -m unittest discover -s tests
```

`scripts/check_yaml_parity.py` compares the built-in YAML reader with PyYAML on the fetched files (needs PyYAML).
