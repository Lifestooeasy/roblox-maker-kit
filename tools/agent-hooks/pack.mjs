#!/usr/bin/env node
// pack.mjs — build a context pack: concatenate named files (or line ranges) into one
// markdown file with a stamp, so a lane's first call can be the edit.
// Why: about a quarter of a writing lane's calls went to finding and reading files the
// lead already knew about.
//
// REFUSES (exit 2) a whole file over --max-bytes (default 40000) unless a line range is
// given: a lane once died after reading millions of tokens of large files.
// WARNS when the pack is over --budget tokens (default 6000, estimate chars / 3.6).
//
// Usage:
//   node hooks/pack.mjs [--title "<job>"] [--goal "<one paragraph>"] [--run "<verify command>"]
//        [--max-bytes 40000] [--budget 6000] [--no-rules] [--out pack.md] <file> <file:10-80> ...
// Without --out the pack goes to stdout. The stamp line holds date, file count, size and a
// short sha256 so a reader can tell two packs apart.
import fs from "node:fs";
import crypto from "node:crypto";

const args = process.argv.slice(2);
const opt = { title: "context pack", goal: "", run: "", maxBytes: 40000, budget: 6000, rules: true, out: "", files: [] };
for (let i = 0; i < args.length; i++) {
  const a = args[i], v = args[i + 1];
  if (a === "--title") { opt.title = v; i++; }
  else if (a === "--goal") { opt.goal = v; i++; }
  else if (a === "--run") { opt.run = v; i++; }
  else if (a === "--max-bytes") { opt.maxBytes = Number(v); i++; }
  else if (a === "--budget") { opt.budget = Number(v); i++; }
  else if (a === "--out") { opt.out = v; i++; }
  else if (a === "--no-rules") opt.rules = false;
  else if (a === "-h" || a === "--help") { console.log(fs.readFileSync(new URL(import.meta.url), "utf8").split("\n").slice(1, 16).join("\n")); process.exit(0); }
  else opt.files.push(a);
}
if (!opt.files.length) { console.error("pack: name at least one file (path or path:start-end)"); process.exit(2); }

const numbered = (lines, from) => lines.map((l, i) => `${String(from + i).padStart(5)}  ${l}`).join("\n");
const fence = (s) => (s.includes("```") ? "~~~" : "```");
const parts = [];
for (const spec of opt.files) {
  const m = spec.match(/^(.*?):(\d+)-(\d+)$/);
  const file = m ? m[1] : spec;
  if (!fs.existsSync(file)) { parts.push(`### ${file}\n(missing)`); continue; }
  if (fs.statSync(file).isDirectory()) { parts.push(`### ${file}/ (directory)\n${fs.readdirSync(file).slice(0, 40).join("\n")}`); continue; }
  const size = fs.statSync(file).size;
  if (!m && size > opt.maxBytes) { console.error(`pack: ${file} is ${size} bytes (> ${opt.maxBytes}); give a line range (${file}:start-end)`); process.exit(2); }
  const lines = fs.readFileSync(file, "utf8").split("\n");
  const [a, b] = m ? [Number(m[2]), Math.min(Number(m[3]), lines.length)] : [1, lines.length];
  const body = numbered(lines.slice(a - 1, b), a);
  const f = fence(body);
  parts.push(`### ${file} ${m ? `lines ${a}-${b} (of ${lines.length})` : `(${lines.length} lines, complete)`}\n${f}\n${body}\n${f}`);
}

const sections = [];
if (opt.goal) sections.push(`## Goal\n${opt.goal}`);
sections.push(`## Excerpts (already read for you; do not re-open to orient)\n\n${parts.join("\n\n")}`);
if (opt.run) sections.push(`## Run\n\`${opt.run}\` — prints totals; open the full output only if it fails.`);
if (opt.rules) sections.push([
  "## Lane rules",
  "- Issue every independent tool call in the SAME message.",
  "- Everything above is already read: go straight to the edit.",
  "- Never read a large file whole: search, then read a range.",
  "- Never sleep-poll or background a job and wait: foreground with a timeout.",
  "- Finish with: files changed, the Run command's totals line, any rule you could not meet.",
].join("\n"));

const body = sections.join("\n\n");
const tokens = Math.round(body.length / 3.6);
const sha = crypto.createHash("sha256").update(body).digest("hex").slice(0, 12);
const stamp = `<!-- pack: built ${new Date().toISOString().slice(0, 16).replace("T", " ")} · files ${opt.files.length} · ${body.length} chars ≈ ${tokens} tokens · sha ${sha} -->`;
const text = `# Pack: ${opt.title}\n${stamp}\n\n${body}\n`;
if (tokens > opt.budget) console.error(`pack: ≈${tokens} tokens, over budget ${opt.budget}: trim with line ranges`);
if (opt.out) { fs.writeFileSync(opt.out, text); console.error(`pack: wrote ${opt.out} (≈${tokens} tokens, sha ${sha})`); }
else process.stdout.write(text);
