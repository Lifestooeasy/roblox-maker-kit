#!/usr/bin/env python3
"""Batch vision judge: many screenshots + numbered contracts -> ONE cheap model call -> compact JSON verdicts.

    python3 judge.py --manifest out/r1/manifest.json                 # shots with a "contract"
    python3 judge.py --shot a.png contracts/a.md --shot b.png contracts/b.md
    options: --backend cli|ollama|api  --model haiku|gemma4:31b-mlx|...  --batch 6  --max-edge 1280
             --control img contract (extra deliberately-broken inputs; must FAIL)  --no-auto-control

Images never pass through the calling agent: this script reads files and prints one line per shot.
Positive control: every call includes at least one input that must FAIL (by default a blank frame paired with
a real contract, plus any --control / manifest "control": true shots). If any control PASSES, the whole
batch is untrustworthy: exit 2 and no PASS verdicts are reported.
Exit: 0 all PASS, 1 some FAIL, 2 abort (bad input, backend error, control passed).

Backends
  cli    : `claude -p` on the subscription with a ~0.6k-token prefix (no tools, no MCP, no settings, custom
           system prompt) and images sent inline as stream-json content blocks (no Read tool round-trip).
  ollama : local vision model (default gemma4:31b-mlx, Apache-2.0) via http://127.0.0.1:11434. Free.
  api    : Anthropic Messages API via the `anthropic` SDK (needs ANTHROPIC_API_KEY; pay-as-you-go).
Contract format: lines "N. statement"; others ignored.
"""
import argparse, base64, io, json, os, random, re, shutil, subprocess, sys, tempfile, time, urllib.request

LINE_RE = re.compile(r"^\s*(\d+)\.\s+(.+?)\s*$")
SYSTEM = ("You check game screenshots against numbered statements. For each image, answer every statement listed "
          "for that image: pass=true only if you can SEE it is true in that image; if unsure or not visible, "
          "pass=false. Judge each image on its own. Keep each 'why' under 12 words.")
SCHEMA = {
    "type": "object", "additionalProperties": False, "required": ["images"],
    "properties": {"images": {"type": "array", "items": {
        "type": "object", "additionalProperties": False, "required": ["image", "lines"],
        "properties": {"image": {"type": "integer"}, "lines": {"type": "array", "items": {
            "type": "object", "additionalProperties": False, "required": ["n", "pass", "why"],
            "properties": {"n": {"type": "integer"}, "pass": {"type": "boolean"}, "why": {"type": "string"}}}}}}}},
}


def abort(msg):
    print("ABORT: " + msg, file=sys.stderr)
    sys.exit(2)


def parse_contract(path):
    with open(path, encoding="utf-8") as f:
        out = [(int(m.group(1)), m.group(2)) for m in map(LINE_RE.match, f.read().splitlines()) if m]
    if not out:
        abort("contract has no numbered lines: " + path)
    return out


def prep_image(path, max_edge, upscale=1.0):
    """-> (media_type, base64) JPEG, long edge <= max_edge. Downscaling is the main image-token lever."""
    from PIL import Image
    im = Image.open(path).convert("RGB")
    if upscale and upscale != 1.0:
        im = im.resize((round(im.width * upscale), round(im.height * upscale)), Image.LANCZOS)
    s = min(1.0, float(max_edge) / max(im.size))
    if s < 1.0:
        im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    b = io.BytesIO()
    im.save(b, "JPEG", quality=85)
    return "image/jpeg", base64.b64encode(b.getvalue()).decode(), im.size


def blank_control(path, out_dir):
    """Mean-colour blank frame at the same size: any contract that asserts something visible must FAIL on it."""
    from PIL import Image, ImageStat
    im = Image.open(path).convert("RGB")
    mean = tuple(int(c) for c in ImageStat.Stat(im).mean)
    p = os.path.join(out_dir, "control_blank_%s.png" % os.path.splitext(os.path.basename(path))[0])
    Image.new("RGB", im.size, mean).save(p)
    return p


def build_prompt(items):
    parts = ["There are %d images. Statements for each image follow its label.\n" % len(items)]
    for k, it in enumerate(items, 1):
        parts.append("Image %d statements:\n%s" % (k, "\n".join("%d. %s" % l for l in it["lines"])))
    parts.append('\nReply with ONLY JSON: {"images":[{"image":1,"lines":[{"n":1,"pass":true,"why":"..."}]}]}. '
                 "Include every image and every statement number.")
    return "\n\n".join(parts)


def content_blocks(items, max_edge):
    blocks = []
    for k, it in enumerate(items, 1):
        mt, data, size = prep_image(it["image"], max_edge, it.get("upscale", 1.0))
        it["sent_size"] = list(size)
        blocks.append({"type": "text", "text": "Image %d:" % k})
        blocks.append({"type": "image", "source": {"type": "base64", "media_type": mt, "data": data}})
    blocks.append({"type": "text", "text": build_prompt(items)})
    return blocks


def extract_json(text):
    s = text.find("{")
    while s >= 0:
        depth, ins, esc = 0, False, False
        for i in range(s, len(text)):
            c = text[i]
            if ins:
                if esc:
                    esc = False
                elif c == "\\":
                    esc = True
                elif c == '"':
                    ins = False
            elif c == '"':
                ins = True
            elif c == "{":
                depth += 1
            elif c == "}":
                depth -= 1
                if depth == 0:
                    try:
                        obj = json.loads(text[s:i + 1])
                        if isinstance(obj, dict) and "images" in obj:
                            return obj
                    except ValueError:
                        pass
                    break
        s = text.find("{", s + 1)
    return None


def call_cli(items, model, max_edge):
    exe = shutil.which("claude") or os.path.expanduser("~/.local/bin/claude")
    msg = {"type": "user", "message": {"role": "user", "content": content_blocks(items, max_edge)}}
    cwd = tempfile.mkdtemp(prefix="judge-")  # empty dir: no project CLAUDE.md, no auto-memory for this path
    cmd = [exe, "-p", "--model", model, "--tools", "", "--strict-mcp-config", "--setting-sources", "",
           "--disable-slash-commands", "--no-session-persistence", "--system-prompt", SYSTEM,
           "--input-format", "stream-json", "--output-format", "stream-json", "--verbose",
           "--json-schema", json.dumps(SCHEMA)]
    r = subprocess.run(cmd, input=json.dumps(msg) + "\n", capture_output=True, text=True, cwd=cwd, timeout=600)
    shutil.rmtree(cwd, ignore_errors=True)
    final = None
    for line in r.stdout.splitlines():
        try:
            d = json.loads(line)
        except ValueError:
            continue
        if d.get("type") == "result":
            final = d
    if not final:
        abort("claude CLI gave no result (exit %d): %s" % (r.returncode, (r.stderr or r.stdout)[-400:]))
    if final.get("is_error"):
        abort("claude CLI error: %s" % str(final.get("result"))[:400])
    obj = final.get("structured_output") or extract_json(final.get("result") or "")
    u = final.get("usage") or {}
    meta = {"cost_usd": final.get("total_cost_usd"), "input_tokens": u.get("input_tokens", 0) + u.get("cache_read_input_tokens", 0)
            + u.get("cache_creation_input_tokens", 0), "output_tokens": u.get("output_tokens"), "model": model}
    return obj, meta


def call_ollama(items, model, max_edge, host="http://127.0.0.1:11434"):
    """One request per image: Ollama's chat API cannot interleave labels with images, and in multi-image
    requests local models mixed up which statements belong to which image (measured with gemma4:31b)."""
    t0 = time.time()
    images, tin, tout = [], 0, 0
    for k, it in enumerate(items, 1):
        _, data, size = prep_image(it["image"], max_edge, it.get("upscale", 1.0))
        it["sent_size"] = list(size)
        text = ("Statements for this image:\n%s\n\nReply with ONLY JSON: "
                '{"images":[{"image":1,"lines":[{"n":1,"pass":true,"why":"..."}]}]}. Include every statement number.'
                % "\n".join("%d. %s" % l for l in it["lines"]))
        body = {"model": model, "stream": False, "format": SCHEMA, "think": False, "options": {"temperature": 0},
                "messages": [{"role": "system", "content": SYSTEM}, {"role": "user", "content": text, "images": [data]}]}
        req = urllib.request.Request(host + "/api/chat", data=json.dumps(body).encode(),
                                     headers={"Content-Type": "application/json"})
        try:
            with urllib.request.urlopen(req, timeout=900) as resp:
                d = json.loads(resp.read())
        except Exception as e:
            abort("ollama call failed: %s" % e)
        obj = extract_json(d.get("message", {}).get("content", "")) or {"images": []}
        for im in obj.get("images", [])[:1]:
            im["image"] = k
            images.append(im)
        tin += d.get("prompt_eval_count") or 0
        tout += d.get("eval_count") or 0
    return {"images": images}, {"cost_usd": 0.0, "seconds": round(time.time() - t0, 1), "input_tokens": tin,
                                "output_tokens": tout, "model": model, "requests": len(items)}


def call_api(items, model, max_edge):
    try:
        import anthropic
    except ImportError:
        abort("api backend needs `pip install anthropic` and ANTHROPIC_API_KEY")
    client = anthropic.Anthropic()
    resp = client.messages.create(
        model=model, max_tokens=4000, system=SYSTEM,
        output_config={"effort": "low", "format": {"type": "json_schema", "schema": SCHEMA}},
        messages=[{"role": "user", "content": content_blocks(items, max_edge)}])
    if resp.stop_reason == "refusal":
        abort("model refused")
    text = "".join(b.text for b in resp.content if b.type == "text")
    u = resp.usage
    return extract_json(text), {"input_tokens": u.input_tokens, "output_tokens": u.output_tokens, "model": model}


def score(items, obj):
    by = {}
    for im in (obj or {}).get("images", []):
        try:
            by[int(im.get("image"))] = {int(l["n"]): l for l in im.get("lines", []) if isinstance(l, dict) and "n" in l}
        except (TypeError, ValueError):
            pass
    out = []
    for k, it in enumerate(items, 1):
        got = by.get(k, {})
        fails = []
        lines = []
        for n, text in it["lines"]:
            l = got.get(n)
            ok = bool(l) and l.get("pass") is True  # missing -> FAIL
            lines.append({"n": n, "pass": ok, "why": (l or {}).get("why", "no verdict")})
            if not ok:
                fails.append(n)
        out.append({"id": it["id"], "image": it["image"], "contract": it.get("contract"), "control": it.get("control", False),
                    "pass": not fails, "failed_lines": fails, "lines": lines})
    return out


def main(argv=None):
    ap = argparse.ArgumentParser(description="Batch vision judge with positive control")
    ap.add_argument("--manifest")
    ap.add_argument("--shot", nargs=2, action="append", default=[], metavar=("IMAGE", "CONTRACT"))
    ap.add_argument("--control", nargs=2, action="append", default=[], metavar=("IMAGE", "CONTRACT"))
    ap.add_argument("--no-auto-control", action="store_true")
    ap.add_argument("--backend", default=os.environ.get("JUDGE_BACKEND", "cli"), choices=["cli", "ollama", "api"])
    ap.add_argument("--model")
    ap.add_argument("--batch", type=int, default=6, help="images per model call (controls included)")
    ap.add_argument("--max-edge", type=int, default=1280)
    ap.add_argument("--use-crops", action="store_true", help="judge manifest crop images when present")
    ap.add_argument("--upscale", type=float, default=1.0)
    ap.add_argument("--out")
    ap.add_argument("--seed", type=int, default=None)
    a = ap.parse_args(argv)
    model = a.model or {"cli": "haiku", "ollama": "gemma4:31b-mlx", "api": "claude-haiku-5-5"}[a.backend]

    items = []
    base = os.path.dirname(os.path.abspath(a.manifest)) if a.manifest else os.getcwd()
    if a.manifest:
        with open(a.manifest) as f:
            man = json.load(f)
        for s in man.get("shots", []):
            if s.get("contract") and (s.get("image") or s.get("crop_image")):
                img = s.get("crop_image") if a.use_crops and s.get("crop_image") else s["image"]
                c = s["contract"] if os.path.isabs(s["contract"]) else os.path.join(base, s["contract"])
                items.append({"id": s["id"], "image": img, "contract": c, "control": bool(s.get("control"))})
    for img, c in a.shot:
        items.append({"id": os.path.splitext(os.path.basename(img))[0], "image": img, "contract": c})
    for img, c in a.control:
        items.append({"id": "control:" + os.path.basename(img), "image": img, "contract": c, "control": True})
    if not [i for i in items if not i.get("control")]:
        abort("nothing to judge")
    for it in items:
        if not os.path.isfile(it["image"]):
            abort("image missing: " + it["image"])
        it["lines"] = parse_contract(it["contract"])
        it["upscale"] = a.upscale
    tmp = tempfile.mkdtemp(prefix="judge-ctl-")
    rng = random.Random(a.seed)
    real = [i for i in items if not i.get("control")]
    controls = [i for i in items if i.get("control")]
    nb = max(1, -(-len(real) // max(1, a.batch - 1)))
    batches = [real[i::nb] for i in range(nb)]
    results, metas = [], []
    for bi, b in enumerate(batches):
        batch = list(b)
        mine = controls[bi::nb] if controls else []
        if not a.no_auto_control or not mine:
            src = rng.choice(b)
            batch.append({"id": "control:blank:" + src["id"], "image": blank_control(src["image"], tmp), "contract": src["contract"],
                          "lines": src["lines"], "control": True, "upscale": a.upscale})
        batch += mine
        rng.shuffle(batch)  # controls sit at random positions so the model cannot spot them by order
        call = {"cli": call_cli, "ollama": call_ollama, "api": call_api}[a.backend]
        obj, meta = call(batch, model, a.max_edge)
        if obj is None:
            abort("unparseable judge output for batch %d" % bi)
        meta["images"] = len(batch)
        metas.append(meta)
        results += score(batch, obj)
    shutil.rmtree(tmp, ignore_errors=True)
    bad_controls = [r for r in results if r["control"] and r["pass"]]
    verdict = {"backend": a.backend, "model": model, "calls": metas, "controls_ok": not bad_controls,
               "results": [r for r in results]}
    out = a.out or (os.path.join(base, "verdicts.json") if a.manifest else None)
    if out:
        with open(out, "w") as f:
            json.dump(verdict, f, indent=1)
    cost = sum((m.get("cost_usd") or 0) for m in metas)
    print("judge %s/%s: %d shots + %d controls in %d call(s), $%.4f%s" % (
        a.backend, model, len(real), sum(1 for r in results if r["control"]), len(metas), cost,
        "" if not out else "  -> " + out))
    if bad_controls:
        for r in bad_controls:
            print("  CONTROL PASSED (judge not trustworthy): %s" % r["id"])
        print("ABORT: positive control passed; verdicts discarded")
        return 2
    rc = 0
    for r in results:
        if r["control"]:
            continue
        if r["pass"]:
            print("  PASS %s" % r["id"])
        else:
            rc = 1
            why = "; ".join("%d:%s" % (l["n"], l["why"][:60]) for l in r["lines"] if not l["pass"])
            print("  FAIL %s  lines %s  (%s)" % (r["id"], ",".join(map(str, r["failed_lines"])), why))
    return rc


if __name__ == "__main__":
    sys.exit(main())
