#!/usr/bin/env node
// call-cap.mjs — PreToolUse hook (matcher "*") that counts each SUB-AGENT's tool calls and
// stops it at its cap. The lead session is never counted.
//
// REFUSES every tool call of a sub-agent past its cap + GRACE, with an instruction to end
// its turn with "CAP REQUEST: <N> more calls for <what is left>". Why: lanes past ~100 calls
// were under a third of lanes but about three quarters of spend; each late turn re-reads
// a huge context. Why a grant, not a restart: a restarted lane re-reads everything.
//
// On the way the lane sees its budget: a line every 10 calls, a decision point at half,
// warnings at three quarters and at cap-15, then GRACE calls to commit and checkpoint.
//
// Cap = the first "stop at ~N tool calls" / "call cap N" in the lane's brief (read from the
// lane's transcript), clamped to CALL_CAP_MAX; else CALL_CAP_DEFAULT.
// The transcript lookup assumes sub-agent transcripts sit at
//   <lead transcript without .jsonl>/subagents/agent-<agent_id>.jsonl
// If your harness stores them elsewhere, change laneTranscript(); the default cap still applies.
//
// Lead commands (same file):
//   node hooks/call-cap.mjs show                    lanes with used / cap, newest first
//   node hooks/call-cap.mjs grant <agentId> <extra> raise one lane's cap, then resume it by message
//
// Env: CALL_CAP_DIR (state dir, default <tmpdir>/agent-call-cap), CALL_CAP_DEFAULT (150),
// CALL_CAP_MAX (200), AGENT_HOOKS=0 disables. A broken hook must never wedge a lane: all errors are swallowed.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const CAP_RE = /(?:call[- ]cap|stop at|budget)[^0-9\n]{0,24}(\d{1,4})\s*(?:tool[- ])?calls?/i;
const DEFAULT_CAP = Number(process.env.CALL_CAP_DEFAULT || 150);
const MAX_CAP = Number(process.env.CALL_CAP_MAX || 200);
const GRACE = 8;
// Tools that deliver the lane's final report; never count or deny them (add yours if your harness has one).
const NEVER_DENY = new Set((process.env.CALL_CAP_NEVER_DENY || "SubagentHandback").split(",").filter(Boolean));
const ASK = 'END YOUR TURN with one line: "CAP REQUEST: <N> more calls for <what is left>". The lead can grant it and continue you with your context intact.';
const dir = () => process.env.CALL_CAP_DIR || path.join(os.tmpdir(), "agent-call-cap");

function laneTranscript(p) {
  if (!p.transcript_path) return null;
  return `${p.transcript_path.replace(/\.jsonl$/, "")}/subagents/agent-${p.agent_id}.jsonl`;
}

function capFor(p) {
  try {
    const first = fs.readFileSync(laneTranscript(p), "utf8").split("\n", 1)[0];
    const msg = JSON.parse(first)?.message?.content;
    const text = typeof msg === "string" ? msg : (msg || []).map((b) => b?.text || "").join(" ");
    const m = text.match(CAP_RE);
    if (m) return Math.min(MAX_CAP, Math.max(20, Number(m[1])));
  } catch {}
  return Math.min(MAX_CAP, DEFAULT_CAP);
}

function budgetLine(n, cap) {
  const head = `Lane budget: ${n} of ${cap} calls used.`;
  if (cap >= 60 && n === cap - 15) return `${head} ~15 left: commit working state and plan your checkpoint. If the rest will not fit, ${ASK}`;
  if (n === Math.round((cap * 3) / 4)) return `${head} Three quarters used: finish the outcome in hand; start nothing you cannot finish.`;
  if (n === Math.round(cap / 2)) return `${head} Half used. If the rest of the brief will not fit, say so now: cut scope, or ${ASK}`;
  if (n % 10 === 0) return head;
  return null;
}

function emit(o) {
  process.stdout.write(JSON.stringify({ hookSpecificOutput: { hookEventName: "PreToolUse", ...o } }));
}

function hook() {
  if (process.env.AGENT_HOOKS === "0") return;
  let p;
  try { p = JSON.parse(fs.readFileSync(0, "utf8")); } catch { return; }
  if (!p || typeof p.agent_id !== "string" || !p.agent_id) return; // lead session: never capped
  if (NEVER_DENY.has(p.tool_name)) return;
  fs.mkdirSync(dir(), { recursive: true });
  const f = path.join(dir(), `${p.session_id || "s"}-${p.agent_id}.json`);
  let st;
  try { st = JSON.parse(fs.readFileSync(f, "utf8")); } catch { st = { n: 0, cap: capFor(p) }; }
  st.n += 1;
  fs.writeFileSync(f, JSON.stringify(st));
  const { n, cap } = st;
  if (n > cap + GRACE) emit({ permissionDecision: "deny", permissionDecisionReason: `Lane budget reached (${cap} calls + ${GRACE} grace). Stop using tools. Give your report (done / next / where the checkpoint is), then ${ASK}` });
  else if (n > cap) emit({ additionalContext: `OVER the lane budget (${n} of ${cap}; ${cap + GRACE - n + 1} grace left). Commit, write your checkpoint, then ${ASK}` });
  else { const line = budgetLine(n, cap); if (line) emit({ additionalContext: line }); }
}

function lanes() {
  let names = [];
  try { names = fs.readdirSync(dir()); } catch { return []; }
  return names.filter((x) => x.endsWith(".json")).map((name) => {
    const base = name.slice(0, -5), i = base.lastIndexOf("-"), file = path.join(dir(), name);
    try { return { file, session: base.slice(0, i), agent: base.slice(i + 1), st: JSON.parse(fs.readFileSync(file, "utf8")), mtime: fs.statSync(file).mtimeMs }; } catch { return null; }
  }).filter(Boolean).sort((a, b) => b.mtime - a.mtime);
}

function cli([cmd, agent, extraRaw]) {
  if (cmd === "show") {
    const rows = lanes();
    if (!rows.length) console.log("no lanes");
    for (const r of rows) console.log(`${r.agent}  ${r.st.n}/${r.st.cap}  grants ${r.st.grants || 0}  ${Math.round((Date.now() - r.mtime) / 60000)} min ago  session ${r.session}`);
    return 0;
  }
  if (cmd === "grant") {
    const extra = Number(extraRaw);
    const id = String(agent || "").replace(/^agent-/, "");
    if (!id || !Number.isInteger(extra) || extra < 1) { console.error("usage: node call-cap.mjs grant <agentId> <extra calls>"); return 2; }
    const r = lanes().find((x) => x.agent === id);
    if (!r) { console.error(`no lane state for ${id} (try: node call-cap.mjs show)`); return 1; }
    const before = r.st.cap;
    r.st.cap = Math.max(before, r.st.n) + extra; // usable in full even after denied calls
    r.st.grants = (r.st.grants || 0) + 1;
    fs.writeFileSync(r.file, JSON.stringify(r.st));
    console.log(`granted ${id}: cap ${before} -> ${r.st.cap} (used ${r.st.n}). Continue it by sending it a message.`);
    return 0;
  }
  console.error("usage: node call-cap.mjs show | grant <agentId> <extra>   (no args = hook mode, reads stdin)");
  return 2;
}

try {
  if (process.argv.length > 2) process.exitCode = cli(process.argv.slice(2));
  else hook();
} catch { /* never wedge a lane */ }
