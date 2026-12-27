#!/usr/bin/env bash
# Clone or update Roblox/creator-docs (CC-BY-4.0 content) as a shallow, blobless, sparse
# checkout of TEXT only (md + yaml under content/en-us). Images/video (~GBs) are never fetched.
# Writes sources/creator-docs.manifest.json with commit hash + date.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/sources/creator-docs"
URL="https://github.com/Roblox/creator-docs.git"
mkdir -p "$ROOT/sources"
if [ ! -d "$DEST/.git" ]; then
  git clone -q --depth 1 --filter=blob:none --no-checkout "$URL" "$DEST"
  git -C "$DEST" sparse-checkout init --no-cone
  git -C "$DEST" sparse-checkout set \
    '/content/en-us/**/*.md' '/content/en-us/**/*.yaml' '/LICENSE' '/LICENSE-CODE' '/README.md'
  git -C "$DEST" checkout -q main
else
  git -C "$DEST" fetch -q --depth 1 origin main
  git -C "$DEST" reset -q --hard origin/main
fi
HASH="$(git -C "$DEST" rev-parse HEAD)"
CDATE="$(git -C "$DEST" log -1 --format=%cI)"
FDATE="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
NMD="$(find "$DEST/content/en-us" -name '*.md' | wc -l | tr -d ' ')"
NYAML="$(find "$DEST/content/en-us" -name '*.yaml' | wc -l | tr -d ' ')"
cat > "$ROOT/sources/creator-docs.manifest.json" <<JSON
{"repo": "$URL", "commit": "$HASH", "commit_date": "$CDATE", "fetched_at": "$FDATE",
 "licence": "CC-BY-4.0 (content, see LICENSE); code under LICENSE-CODE",
 "md_files": $NMD, "yaml_files": $NYAML}
JSON
cat "$ROOT/sources/creator-docs.manifest.json"
