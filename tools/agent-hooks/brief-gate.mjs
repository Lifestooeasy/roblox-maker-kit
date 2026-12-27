#!/usr/bin/env node
// brief-gate.mjs — PreToolUse hook on the sub-agent dispatch tool (Agent|Task).
//
// REFUSES a dispatch whose brief lacks:
//   1. `model` on the call (forks exempt): without it the sub-agent inherits the lead's
//      model; three such dispatches once cost about a million tokens in a day.
//   2. a call cap in the brief ("stop at ~N tool calls"), at most MAX_CAP: uncapped lanes
//      ran 200–400 turns and held most of the spend.
//   3. a context pack: a "## Context pack" section, a pointer "Context pack: <file>.md"
//      (the file must exist), or "no-pack: <reason>" (refused for writing lanes): lanes
//      without one spent their first 20–30 calls orienting.
//   4. for writing lanes, ONE closing command: "Close: <command>" or "Close: none — <reason>":
//      lanes reported "done" with checks red and follow-up lanes finished their job.
//
// Config (env): BRIEF_GATE_MAX_CAP (default 200), BRIEF_GATE_WRITERS (comma list of agent
// types that write; default code-lane,content-writer), AGENT_HOOKS=0 turns it off.
//
// Hook use:  node hooks/brief-gate.mjs            (reads the hook JSON on stdin)
// CLI use:   node hooks/brief-gate.mjs <brief.md> [--type code-lane] [--model opus]
//            prints the problems for a brief file; exit 1 if any. Check a brief before dispatch.
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const MAX_CAP = Number(process.env.BRIEF_GATE_MAX_CAP || 200);
const WRITERS = new Set((process.env.BRIEF_GATE_WRITERS || "code-lane,content-writer").split(",").map((s) => s.trim()).filter(Boolean));
const EXEMPT = new Set(["claude-code-guide", "statusline-setup"]);

export const CAP_RE = /(?:call[- ]cap|stop at|budget)[^0-9\n]{0,24}(\d{1,4})\s*(?:tool[- ])?calls?/i;
const INLINE_PACK_RE = /^[\s#*>_-]*context pack\b(?![^\n]*:\s*\S+\.md)/im;
const POINTER_RE = /context pack[^\n:]{0,40}:\s*[`"']?([^\s`"']+\.md)\b/gi;
const NO_PACK_RE = /\bno-pack:\s*\S/i;
const CLOSE_RE = /^[\s>*_`-]*close:\s*(.+)$/im;

/** input = the dispatch tool's input ({ subagent_type, model, prompt }); cwd resolves pack paths. */
export function problems(input, cwd = process.cwd()) {
  const type = input?.subagent_type || "";
  if (EXEMPT.has(type)) return [];
  const brief = String(input?.prompt || "");
  const out = [];

  if (!input?.model && type !== "fork") out.push("pass `model` on the dispatch call (a top model by default; a small one only for short mechanical lanes)");

  const cap = brief.match(CAP_RE);
  if (!cap) out.push(`state a call cap in the brief ("Stop at ~N tool calls", N ≤ ${MAX_CAP}); grant more later instead of briefing big`);
  else if (Number(cap[1]) > MAX_CAP) out.push(`call cap ${cap[1]} is over ${MAX_CAP}: brief ≤ ${MAX_CAP} and grant more when the lane asks`);

  const writer = WRITERS.has(type);
  const pointers = [...brief.matchAll(POINTER_RE)].map((m) => m[1]);
  const missing = pointers.filter((p) => !fs.existsSync(path.resolve(cwd, p)));
  if (missing.length) out.push(`context pack file not found: ${missing.join(", ")} — build it first (node hooks/pack.mjs … --out <file>.md)`);
  else if (!pointers.length && !INLINE_PACK_RE.test(brief)) {
    if (!NO_PACK_RE.test(brief)) out.push(`add a context pack: a "## Context pack" section, "Context pack: <file>.md", or "no-pack: <reason>" (read-only lanes only)`);
    else if (writer) out.push(`"no-pack" is not allowed for ${type}: a writing lane gets a pack so its first call can be the edit`);
  }

  if (writer && !CLOSE_RE.test(brief)) out.push(`name the lane's ONE closing command: "Close: <command>" (or "Close: none — <reason>"); the lane may not finish until it passes`);
  return out;
}

function deny(reason) {
  process.stdout.write(JSON.stringify({ hookSpecificOutput: { hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: reason } }));
}

function cli(argv) {
  const file = argv[0];
  const flag = (f) => { const i = argv.indexOf(f); return i >= 0 ? argv[i + 1] : undefined; };
  if (!file || file === "-h" || file === "--help") { console.error("usage: node brief-gate.mjs <brief.md> [--type <agent>] [--model <m>]"); return 2; }
  const p = problems({ prompt: fs.readFileSync(file, "utf8"), subagent_type: flag("--type") || "", model: flag("--model") }, path.dirname(path.resolve(file)));
  if (!p.length) { console.log("brief OK"); return 0; }
  p.forEach((x, i) => console.log(`${i + 1}. ${x}`));
  return 1;
}

// compare real paths: a folder name with a space, or a link, must not switch the gate off
const self = fileURLToPath(import.meta.url);
if (process.argv[1] && fs.existsSync(process.argv[1]) && fs.realpathSync(process.argv[1]) === fs.realpathSync(self)) {
  if (process.argv.length > 2) process.exitCode = cli(process.argv.slice(2));
  else {
    let raw = "";
    process.stdin.on("data", (d) => (raw += d));
    process.stdin.on("end", () => {
      if (process.env.AGENT_HOOKS === "0") return;
      let h; try { h = JSON.parse(raw); } catch { return; }
      if (h.tool_name !== "Agent" && h.tool_name !== "Task") return;
      const p = problems(h.tool_input, h.cwd || process.cwd());
      if (p.length) deny(`Brief is missing: ${p.map((x, i) => `(${i + 1}) ${x}`).join("; ")}. Also say: "issue independent calls in one message"; never sleep-poll.`);
    });
  }
}
