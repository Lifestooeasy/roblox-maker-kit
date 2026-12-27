#!/usr/bin/env python3
"""leak_check.py: search a folder for things that must not be published. No packages needed.

    python3 leak_check.py FOLDER [--private-list FILE] [--allow FILE]

Exit 0 clean, 1 something found, 2 it could not look (so never read 2 as "clean").
See README.md for the kinds, the private list and the allow file.
"""
import argparse, fnmatch, gzip, hashlib, io, math, os, re, sys, zipfile, zlib

MAX_BYTES = 200 * 1024 * 1024
SKIP_DIRS = {".git"}
ALLOW_NAME = ".leakallow"

# kind, pattern. If a pattern has a group, the group is the secret.
SPECIFIC = [
    ("github-token", r"\b(?:gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{22,})"),
    ("aws-key", r"\b(?:AKIA|ASIA)[0-9A-Z]{16}\b"),
    ("google-key", r"\b(?:AIza[0-9A-Za-z_\-]{35}|GOCSPX-[0-9A-Za-z_\-]{20,}|ya29\.[0-9A-Za-z_\-]{20,})"),
    ("slack-token", r"\bxox[abposr]-[0-9A-Za-z\-]{10,}|hooks\.slack\.com/services/[A-Za-z0-9/]{20,}"),
    ("anthropic-key", r"\bsk-ant-[A-Za-z0-9_\-]{20,}"),
    ("openai-key", r"\bsk-(?!ant-)(?:proj-|svcacct-|admin-)?[A-Za-z0-9_\-]{32,}"),
    ("roblox-cookie", r"_\|WARNING:-DO-NOT-SHARE-THIS[^\s\"']*|\.ROBLOSECURITY[\"']?\s*[=:\t]\s*[\"']?([A-Za-z0-9_|:.\-]{30,})"),
    ("roblox-api-key", r"(?i)(?:x-api-key|roblox\w*key|open_?cloud\w*key)[\"']?\s*[=:]\s*[\"']?([A-Za-z0-9+/=_\-]{30,})"),
    ("private-key", r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY(?: BLOCK)?-----"),
]

SECRET_NAME = r"(?:password|passwd|pwd|passphrase|secret|token|api[_\-]?key|access[_\-]?key|client[_\-]?secret)"
# quoted value anywhere; NAME=value in capitals anywhere; bare value in settings files
QUOTED = re.compile(r"(?i)(?<![A-Za-z])" + SECRET_NAME + r"\w{0,20}[\"']?\s*(?::=|=|:)\s*([\"'])((?:(?!\1).){6,200})\1")
ENVSTYLE = re.compile(r"^\s*(?:export\s+)?[A-Z0-9_]*(?:PASSWORD|PASSWD|PWD|SECRET|TOKEN|API_?KEY|ACCESS_KEY)[A-Z0-9_]*=([^\s\"'$(){}<>]{6,})")
BARE = re.compile(r"(?i)^\s*[\w.\-]{0,40}" + SECRET_NAME + r"\w{0,20}\s*[=:]\s*([^\s\"'$(){}<>\[\],#]{6,})\s*(?:#.*)?$")
SETTINGS_EXT = (".env", ".ini", ".cfg", ".conf", ".properties", ".yaml", ".yml", ".toml")
PLACEHOLDER = re.compile(r"(?i)^(?:your[_\- ]|<|\$|\{|%|\*+$|x{4,}|\.{3}|change[_\-]?me|example|dummy|redacted|none$|null$|true$|false$|os\.|process\.env)")

EMAIL = re.compile(r"(?<![A-Za-z0-9._%+\-])[A-Za-z0-9._%+\-]{1,64}@[A-Za-z0-9\-]{1,63}(?:\.[A-Za-z0-9\-]{1,63}){0,6}\.[A-Za-z]{2,24}(?![A-Za-z0-9])")
NOT_MAIL = re.compile(r"(?i)(?:@example\.(?:com|org|net)|\.(?:invalid|example|png|jpe?g|gif|webp|svg))$")
HOME = re.compile(r"(?:/Users/|(?<![A-Za-z0-9_.\-])/home/|(?<![A-Za-z])[A-Za-z]:(?:\\{1,2}|/)Users(?:\\{1,2}|/))([^/\\\s\"'`:;,()\[\]|]+)")
NOT_HOME = re.compile(r"(?i)^(?:\.|…|<|\$|\{|%|\*|your[_\-]|shared$|public$)")
NUMBER = re.compile(r"(?<![A-Za-z0-9.])\d{8,19}(?![A-Za-z0-9])(?!\.\d)")
NOT_ID = re.compile(r"^(?:0+|[1-9]\d?0{6,}|2147(?:48364[78])|4294(?:96729[56]))$")
TOKEN = re.compile(r"(?<![A-Za-z0-9+/_\-])[A-Za-z0-9+/_\-]{32,}={0,2}")


def entropy(s):
    return -sum(n / len(s) * math.log2(n / len(s)) for n in (s.count(c) for c in set(s)))


def looks_random(s):
    if "/" in s and max(map(len, s.split("/"))) < 24:
        return False  # a path
    return bool(re.search(r"[a-z]", s) and re.search(r"[A-Z]", s) and len(re.findall(r"\d+", s)) >= 2
                and not re.search(r"[a-z]{8}", s) and entropy(s) >= 4.2)


def scan_line(line, settings_file, private):
    """-> list of (start, end, kind). Specific kinds first; loose kinds never overlap them."""
    hits = []
    for kind, rx in SPECIFIC:
        for m in re.finditer(rx, line):
            g = 1 if m.lastindex and m.group(1) else 0
            hits.append((m.start(g), m.end(g), kind))
    for rx, g in [(QUOTED, 2), (ENVSTYLE, 1)] + ([(BARE, 1)] if settings_file else []):
        for m in rx.finditer(line):
            if not PLACEHOLDER.match(m.group(g)):
                hits.append((m.start(g), m.end(g), "password"))
    if "@" in line:
        hits += [(m.start(), m.end(), "email") for m in EMAIL.finditer(line) if not NOT_MAIL.search(m.group())]
    hits += [(m.start(), m.end(), "home-folder") for m in HOME.finditer(line) if not NOT_HOME.match(m.group(1))]
    low = line.lower()
    for word in private:
        for m in re.finditer(re.escape(word), low):
            a, b = m.span()
            # short words must stand alone, or they hit inside every other word
            if len(word) >= 4 or not ((a and low[a - 1].isalnum()) or (b < len(low) and low[b].isalnum())):
                hits.append((a, b, "private-word"))
    taken = [(a, b) for a, b, _ in hits]
    free = lambda a, b: all(b <= x or a >= y for x, y in taken)
    for m in NUMBER.finditer(line):
        if free(*m.span()) and not NOT_ID.match(m.group()):
            hits.append((m.start(), m.end(), "roblox-id"))
    for m in TOKEN.finditer(line):
        if free(*m.span()) and looks_random(m.group()):
            hits.append((m.start(), m.end(), "long-random"))
    out, seen = [], set()
    for h in sorted(hits):
        if h not in seen:
            seen.add(h)
            out.append(h)
    return out


def mask(text, kind):
    keep = {"password": 0, "private-word": 1, "private-key": 16, "home-folder": 7, "roblox-id": 2}.get(kind, 4)
    return "%s***(%d chars)" % (text[:keep], len(text))


def mask_path(rel, private):
    for a, b, kind in reversed(scan_line(rel, False, private)):
        rel = rel[:a] + mask(rel[a:b], kind) + rel[b:]
    return rel


def lz4_block(data, size):
    out, i = bytearray(), 0
    while i < len(data):
        token = data[i]
        i += 1
        lit = token >> 4
        if lit == 15:
            while True:
                lit += data[i]
                i += 1
                if data[i - 1] != 255:
                    break
        out += data[i:i + lit]
        i += lit
        if i >= len(data):
            break
        off = data[i] | data[i + 1] << 8
        i += 2
        n = token & 15
        if n == 15:
            while True:
                n += data[i]
                i += 1
                if data[i - 1] != 255:
                    break
        if not 0 < off <= len(out):
            raise ValueError("bad LZ4 offset")
        for _ in range(n + 4):
            out.append(out[-off])
        if len(out) > size:
            raise ValueError("bad LZ4 length")
    if len(out) != size:
        raise ValueError("bad LZ4 length")
    return bytes(out)


def unpack(data, depth=0):
    """Yield the bytes hidden in compressed parts. Raises ValueError for what it cannot open."""
    if depth > 3:
        raise ValueError("packed too deeply")
    if data[:4] in (b"PK\x03\x04", b"PK\x05\x06"):
        with zipfile.ZipFile(io.BytesIO(data)) as z:
            for info in z.infolist():
                if info.file_size > MAX_BYTES:
                    raise ValueError("zip member too large")
                inner = z.read(info)
                yield info.filename.encode("utf-8", "replace")
                yield inner
                yield from unpack(inner, depth + 1)
    elif data[:2] == b"\x1f\x8b":
        inner = gzip.decompress(data)
        yield inner
        yield from unpack(inner, depth + 1)
    elif data[:8] == b"\x89PNG\r\n\x1a\n":
        i = 8
        while i + 8 <= len(data):
            n, name = int.from_bytes(data[i:i + 4], "big"), data[i + 4:i + 8]
            body = data[i + 8:i + 8 + n]
            if name == b"zTXt":
                yield zlib.decompress(body[body.index(b"\0") + 2:])
            elif name == b"iTXt":
                k = body.index(b"\0")
                if body[k + 1] == 1:
                    rest = body[k + 3:].split(b"\0", 2)
                    yield zlib.decompress(rest[2])
            i += 12 + n
    elif data[:5] == b"%PDF-":
        for m in re.finditer(rb"stream\r?\n", data):
            try:
                yield zlib.decompressobj().decompress(data[m.end():], MAX_BYTES)
            except zlib.error:
                pass  # not a Flate stream (a picture, for one)
    elif data[:8] == b"<roblox!":
        i = 32
        while i + 16 <= len(data):
            packed = int.from_bytes(data[i + 4:i + 8], "little")
            size = int.from_bytes(data[i + 8:i + 12], "little")
            body = data[i + 16:i + 16 + (packed or size)]
            if packed:
                if body[:4] == b"\x28\xb5\x2f\xfd":
                    raise ValueError("zstd-compressed Roblox file: save it as .rbxlx / .rbxmx and check that")
                if size > MAX_BYTES:
                    raise ValueError("chunk too large")
                body = lz4_block(body, size)
            yield body
            i += 16 + (packed or size)


def texts(data):
    """-> (is_binary, list of lines of text found in the bytes)."""
    if data[:2] in (b"\xff\xfe", b"\xfe\xff"):
        return False, data.decode("utf-16", "replace").splitlines()
    if b"\0" not in data[:8192]:
        try:
            return False, data.decode("utf-8-sig").splitlines()
        except UnicodeDecodeError:
            pass
    runs = [m.group().decode("ascii") for m in re.finditer(rb"[\t\x20-\x7e]{6,}", data)]
    runs += [m.group().decode("utf-16-le") for m in re.finditer(rb"(?:[\x20-\x7e]\0){6,}", data)]
    runs += [m.group().decode("utf-16-be") for m in re.finditer(rb"(?:\0[\x20-\x7e]){6,}", data)]
    return True, runs


def load_allow(path):
    rules = []
    with open(path, encoding="utf-8") as f:
        for no, line in enumerate(f, 1):
            line = line.strip()
            if not line or line.startswith("#"):
                continue
            part = [p.strip() for p in line.split("|", 3)]
            if len(part) != 4 or not all(part):
                raise ValueError("allow file line %d needs: path | kind | id | reason" % no)
            rules.append(part[:3])
    return rules


def repo_root(folder):
    p = folder
    while True:
        if os.path.exists(os.path.join(p, ".git")):
            return p
        up = os.path.dirname(p)
        if up == p:
            return folder
        p = up


def load_private(path, folder):
    real = os.path.realpath(path)
    if os.path.commonpath([real, repo_root(folder)]) == repo_root(folder):
        raise ValueError("the private list lies inside the folder or its repo: move it outside")
    with open(real, encoding="utf-8") as f:
        words = [l.strip().lower() for l in f if l.strip() and not l.lstrip().startswith("#")]
    if not words:
        raise ValueError("the private list is empty")
    return words


def scan(folder, private=()):
    """-> (findings, errors). A finding is (rel_path, line_or_None, kind, found_text)."""
    found, errors = [], []

    def walk_error(e):
        errors.append("cannot open folder: %s" % mask_path(os.path.relpath(e.filename, folder), private))

    for root, dirs, files in os.walk(folder, onerror=walk_error):
        dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
        links = [d for d in dirs if os.path.islink(os.path.join(root, d))]
        for d in dirs:
            name_rel = os.path.relpath(os.path.join(root, d), folder).replace(os.sep, "/")
            # only the new part of the path, so one bad folder name is reported once
            for a, b, kind in scan_line(name_rel, False, private):
                if b > len(name_rel) - len(d):
                    found.append((name_rel, 0, kind, name_rel[a:b]))
        for fn in sorted(files) + links:
            path = os.path.join(root, fn)
            rel = os.path.relpath(path, folder).replace(os.sep, "/")
            for a, b, kind in scan_line(rel, False, private):
                if b > len(rel) - len(fn):
                    found.append((rel, 0, kind, rel[a:b]))
            settings = fn.lower().endswith(SETTINGS_EXT) or fn.startswith(".env")
            parts = []
            try:
                if os.path.islink(path):
                    parts = [os.readlink(path).encode("utf-8", "replace")]
                else:
                    if not os.path.isfile(path):
                        raise ValueError("not a normal file")
                    if os.path.getsize(path) > MAX_BYTES:
                        raise ValueError("too large")
                    with open(path, "rb") as f:
                        data = f.read()
                    parts = [data]
                    # keep what opened before a failure: append one by one
                    for inner in unpack(data):
                        parts.append(inner)
            except Exception as e:  # anything we cannot read means "could not look"
                why = e.strerror if isinstance(e, OSError) and e.strerror else str(e)
                errors.append("%s: %s" % (mask_path(rel, private), why))
            for part in parts:
                binary, lines = texts(part)
                for no, line in enumerate(lines, 1):
                    for a, b, kind in scan_line(line, settings, private):
                        found.append((rel, None if binary else no, kind, line[a:b]))
    return list(dict.fromkeys(found)), errors


def main(argv=None):
    ap = argparse.ArgumentParser(description="Search a folder for keys, addresses, home folders and ids.")
    ap.add_argument("folder")
    ap.add_argument("--private-list", help="file outside the repo, one word or phrase per line (or set LEAK_LIST)")
    ap.add_argument("--allow", help="allow file (default: FOLDER/%s if there)" % ALLOW_NAME)
    a = ap.parse_args(argv)
    folder = os.path.realpath(a.folder)
    try:
        if not os.path.isdir(folder):
            raise ValueError("not a folder: %s" % a.folder)
        listfile = a.private_list if a.private_list is not None else os.environ.get("LEAK_LIST")
        private = load_private(listfile, folder) if listfile else []
        default = os.path.join(folder, ALLOW_NAME)
        allow_file = a.allow or (default if os.path.isfile(default) else None)
        rules = load_allow(allow_file) if allow_file else []
    except (OSError, ValueError) as e:
        print("could not look: %s" % e, file=sys.stderr)
        return 2
    found, errors = scan(folder, private)
    shown = allowed = 0
    for rel, line, kind, text in found:
        ident = hashlib.sha256(text.encode("utf-8", "replace")).hexdigest()[:10]
        if any(fnmatch.fnmatchcase(rel, p) and k == kind and i in ("*", ident) for p, k, i in rules):
            allowed += 1
            continue
        shown += 1
        where = "name" if line == 0 else "bin" if line is None else str(line)
        print("%s:%s: %s  %s  id=%s" % (mask_path(rel, private), where, kind, mask(text, kind), ident))
    for e in errors:
        print("could not look: %s" % e, file=sys.stderr)
    print("leak-check: %d find(s), %d allowed, %d not readable, private list: %s"
          % (shown, allowed, len(errors), "%d words" % len(private) if private else "none"))
    return 1 if shown else 2 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
