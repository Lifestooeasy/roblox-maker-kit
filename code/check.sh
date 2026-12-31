#!/usr/bin/env bash
# bash check.sh            every test, example, type check and build of this folder: one line for each, exit 1 when one fails
# bash check.sh saves      only those with this word in their line
# At most 4 run at once. What each of them said lies in build/check. Needs the tools of rokit.toml (rokit install), and the internet the first time.
cd "$(dirname "$0")" || exit 1
export PATH="$HOME/.rokit/bin:$PATH"
TYPES=.cache/roblox-types.txt
LOGS=build/check

work() { # kind, path
	case $1 in
	test) lune run tests/run "$2" ;;
	example) lune run "$2" ;;
	play) cd "$2" && lune run test ;;
	build) rojo build "$2" -o "build/$(echo "$2" | tr '/' '-').rbxl" ;;
	demo | example-place) # scripts that put bricks together: the type checker finds the modules through the places they have in the game
		name=${1%-place}
		cd "$2" && mkdir -p build && rojo sourcemap "$name.project.json" -o build/sourcemap.json && luau-lsp analyze --definitions="../$TYPES" --sourcemap=build/sourcemap.json "$name" ;;
	types)
		if [ -f "$2/default.project.json" ]; then # it asks for its modules through the places they have in the game
			cd "$2" && mkdir -p build && rojo sourcemap -o build/sourcemap.json && luau-lsp analyze --definitions="../$TYPES" --sourcemap=build/sourcemap.json src
		else
			luau-lsp analyze --definitions="$TYPES" "$2/src"
		fi ;;
	esac
}

if [ "$1" = --one ]; then # one check: this is how the script calls itself
	log=$LOGS/$(echo "$2-$3" | tr '/' '-').log
	if (work "$2" "$3") > "$log" 2>&1; then
		printf 'ok    %-13s %-36s %s\n' "$2" "$3" "$(grep -Eo '[0-9]+ passed' "$log" | tail -1)"
		exit 0
	fi
	printf 'FAIL  %-13s %-36s see %s\n' "$2" "$3" "$log"
	exit 1
fi

mkdir -p "$LOGS" .cache
rm -f "$LOGS"/*.log
if [ ! -s "$TYPES" ]; then # what Roblox's own objects are called, for the type checker; made by the authors of luau-lsp
	version=$(sed -nE 's/^luau-lsp = .*@([0-9.]+)"/\1/p' rokit.toml)
	curl -sSfL "https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/$version/scripts/globalTypes.d.luau" -o "$TYPES.new" && mv "$TYPES.new" "$TYPES"
fi

list() {
	for f in */*.spec.luau; do echo "test $f"; done
	for f in */example.luau; do head -1 "$f" | grep -q '^-- lune run' && echo "example ${f%.luau}"; done
	for f in */test.luau; do echo "play ${f%/test.luau}"; done
	for f in */src; do echo "types ${f%/src}"; done
	for f in */demo; do echo "demo ${f%/demo}"; done
	for f in */example.project.json; do echo "example-place ${f%/*}"; done
	for f in */*.project.json; do echo "build $f"; done
}
all=$(list | grep -F -- "${1:-}")
if [ -z "$all" ]; then
	echo "nothing here has \"$1\" in its name"
	exit 1
fi
if echo "$all" | xargs -P 4 -n 2 bash "./$(basename "$0")" --one; then
	echo "all $(echo "$all" | wc -l | tr -d ' ') are fine"
else
	echo "something failed"
	exit 1
fi
