#!/usr/bin/env python3
"""Shows a review page on this computer and keeps the answers.

  python3 serve.py [folder] [port]        folder: page (default), port: 8792  ->  http://localhost:8792/
GET /...         the files of the folder (never the answers, never outside it)
GET /state       the newest answer to each question, from every answers-*.json and the draft
POST /answers    what was sent -> <folder>/answers/answers-<time>.json
POST /autosave   the draft while typing -> <folder>/answers/autosave.json
POST /shot?card=<id>   a screenshot (png, jpg or webp) -> <folder>/answers/shots/
It listens on this computer only. From another one: ssh -L 8792:localhost:8792 THAT_MACHINE"""
import json
import mimetypes
import re
import sys
import time
from functools import partial
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, unquote, urlsplit

MAX_BODY, MAX_SHOT = 1_000_000, 15 * 1024 * 1024


def kind(raw):
    """What a file is, by its first bytes, never by its name."""
    if raw.startswith(b"\x89PNG\r\n\x1a\n"):
        return "png"
    if raw.startswith(b"\xff\xd8\xff"):
        return "jpg"
    if raw[:4] == b"RIFF" and raw[8:12] == b"WEBP":
        return "webp"
    return None


def state(answers):
    merged = {}
    files = sorted(answers.glob("answers-*.json")) + [answers / "autosave.json"]
    for f in files:
        try:
            data = json.loads(f.read_text())
            for qid, a in data["answers"].items():
                # a draft only counts where it is newer than what was sent
                if a.get("at", 0) >= merged.get(qid, {}).get("at", 0):
                    merged[qid] = a
        except (OSError, ValueError, KeyError, AttributeError, TypeError):
            continue
    return merged


class Handler(BaseHTTPRequestHandler):
    def __init__(self, root, *args):
        self.root = Path(root).resolve()
        self.answers = self.root / "answers"
        super().__init__(*args)

    def log_message(self, *args):
        pass

    def send(self, code, body=b"", ctype="text/plain; charset=utf-8"):
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.end_headers()
        self.wfile.write(body)

    def local(self):
        """Refuses a web page elsewhere that points its own name at this computer."""
        host = self.headers.get("Host", "").rsplit(":", 1)[0]
        origin = self.headers.get("Origin")
        return host in ("localhost", "127.0.0.1") and (not origin or urlsplit(origin).hostname in ("localhost", "127.0.0.1"))

    def do_GET(self):
        if not self.local():
            return self.send(403)
        route = unquote(urlsplit(self.path).path)
        if route == "/state":
            return self.send(200, json.dumps(state(self.answers)).encode(), "application/json")
        path = (self.root / (route.lstrip("/") or "index.html")).resolve()
        if not path.is_relative_to(self.root) or path.is_relative_to(self.answers) or not path.is_file():
            return self.send(404)
        self.send(200, path.read_bytes(), mimetypes.guess_type(path.name)[0] or "application/octet-stream")

    def do_POST(self):
        if not self.local():
            return self.send(403)
        parts = urlsplit(self.path)
        if parts.path not in ("/answers", "/autosave", "/shot"):
            return self.send(404)
        try:
            length = int(self.headers.get("Content-Length", 0))
        except ValueError:
            length = 0
        if length <= 0 or length > (MAX_SHOT if parts.path == "/shot" else MAX_BODY):
            return self.send(413)
        raw = self.rfile.read(length)
        stamp = time.strftime("%Y%m%d-%H%M%S") + f"-{time.time_ns() % 1_000_000_000:09d}"
        if parts.path == "/shot":
            ext = kind(raw)
            if not ext:
                return self.send(415)
            card = re.sub(r"[^A-Za-z0-9_-]", "", parse_qs(parts.query).get("card", [""])[0])[:40] or "page"
            (self.answers / "shots").mkdir(parents=True, exist_ok=True)
            name = f"shots/{stamp}-{card}.{ext}"
            (self.answers / name).write_bytes(raw)
            return self.send(200, json.dumps({"path": "answers/" + name}).encode(), "application/json")
        try:
            data = json.loads(raw)
            assert isinstance(data["answers"], dict)
        except (ValueError, KeyError, TypeError, AssertionError):
            return self.send(400)
        self.answers.mkdir(parents=True, exist_ok=True)
        name = "autosave.json" if parts.path == "/autosave" else f"answers-{stamp}.json"
        part = self.answers / (name + ".part")
        part.write_text(json.dumps(data, indent=1, ensure_ascii=False))
        part.replace(self.answers / name)  # written whole, then renamed
        self.send(200, b"saved")


def server(folder, port):
    return ThreadingHTTPServer(("127.0.0.1", port), partial(Handler, folder))


if __name__ == "__main__":
    folder = sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parent / "page"
    port = int(sys.argv[2]) if len(sys.argv) > 2 else 8792
    print(f"http://localhost:{port}/   (stop with Ctrl-C)")
    server(folder, port).serve_forever()
