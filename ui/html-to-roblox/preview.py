"""
preview.py: draws tree.json as an SVG, to see what was read from the page.
MIT licence, see ../../LICENSE.md.
"""
import argparse
import json
import html
import os

TREE_PATH = None
OUT_PATH = None
W, H = 1440, 900

def esc(s):
    return html.escape(s or "", quote=True)

def rgba(c):
    if not c: return None
    return f"rgba({c['r']},{c['g']},{c['b']},{c.get('a',1):.3f})"

def rgb(c):
    if not c: return "rgb(128,128,128)"
    return f"rgb({c['r']},{c['g']},{c['b']})"

def weight_label(w):
    try: n = int(w)
    except: return "400"
    return str(n)

_grad_id = [0]
def next_grad_id():
    _grad_id[0] += 1
    return f"g{_grad_id[0]}"

def render_node(node, defs, out):
    r = node["rect"]
    s = node["styles"]
    x, y, w, h = r["x"], r["y"], r["w"], r["h"]
    rx = s.get("cornerRadius") or 0

    fill = "none"
    if s.get("bgGrad"):
        grad = s["bgGrad"]
        gid = next_grad_id()
        import math
        rad = math.radians(grad["deg"])
        dx = math.sin(rad)
        dy = -math.cos(rad)
        x1 = 0.5 - dx * 0.5
        y1 = 0.5 - dy * 0.5
        x2 = 0.5 + dx * 0.5
        y2 = 0.5 + dy * 0.5
        stops = ""
        n = len(grad["colors"])
        for i, c in enumerate(grad["colors"]):
            t = i / max(1, n - 1)
            stops += f'<stop offset="{t:.3f}" stop-color="{rgb(c)}" stop-opacity="{c.get("a",1):.3f}"/>'
        defs.append(
            f'<linearGradient id="{gid}" x1="{x1:.3f}" y1="{y1:.3f}" '
            f'x2="{x2:.3f}" y2="{y2:.3f}">{stops}</linearGradient>'
        )
        fill = f"url(#{gid})"
    elif s.get("bg") and s["bg"].get("a", 0) > 0.01:
        fill = rgba(s["bg"])

    stroke_attr = ""
    if s.get("borderW", 0) > 0 and s.get("borderColor"):
        bc = s["borderColor"]
        stroke_attr = f' stroke="{rgba(bc)}" stroke-width="{s["borderW"]}"'

    if fill != "none" or stroke_attr:
        out.append(
            f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" '
            f'rx="{rx}" ry="{rx}" fill="{fill}"{stroke_attr}/>'
        )

    if node.get("isIconPlaceholder"):
        out.append(
            f'<rect x="{x:.2f}" y="{y:.2f}" width="{w:.2f}" height="{h:.2f}" '
            f'fill="none" stroke="#8a8fa0" stroke-width="0.5" stroke-dasharray="2 2" opacity="0.6"/>'
        )
        cx, cy = x + w/2, y + h/2
        rr = min(w, h) * 0.25
        out.append(
            f'<circle cx="{cx:.2f}" cy="{cy:.2f}" r="{rr:.2f}" '
            f'fill="none" stroke="#6aa8ff" stroke-width="0.8" opacity="0.7"/>'
        )

    txt = node.get("richText") or node.get("text")
    if txt:
        color = s.get("color") or {"r": 233, "g": 229, "b": 255, "a": 1}
        fs = s.get("fontSize") or 14
        weight = weight_label(s.get("fontWeight"))
        align = s.get("textAlign", "left") or "left"
        if align == "center":
            tx = x + w / 2; anchor = "middle"
        elif align == "right" or align == "end":
            tx = x + w; anchor = "end"
        else:
            tx = x; anchor = "start"
        ty = y + h / 2 + fs * 0.35

        import re
        display = re.sub(r"</?(?:b|i|u|s|font[^>]*)>", "", txt)
        lines = display.split("\n")
        if len(lines) == 1:
            out.append(
                f'<text x="{tx:.2f}" y="{ty:.2f}" font-family="Inter,sans-serif" '
                f'font-size="{fs}" font-weight="{weight}" '
                f'fill="{rgb(color)}" text-anchor="{anchor}">{esc(lines[0])}</text>'
            )
        else:
            line_h = fs * 1.2
            total_h = line_h * len(lines)
            ty0 = y + h / 2 - total_h / 2 + fs
            out.append(f'<text x="{tx:.2f}" y="{ty0:.2f}" font-family="Inter,sans-serif" '
                       f'font-size="{fs}" font-weight="{weight}" '
                       f'fill="{rgb(color)}" text-anchor="{anchor}">')
            for i, line in enumerate(lines):
                dy = 0 if i == 0 else line_h
                out.append(f'<tspan x="{tx:.2f}" dy="{dy}">{esc(line)}</tspan>')
            out.append('</text>')

    for c in node.get("children", []):
        render_node(c, defs, out)


def main():
    global TREE_PATH, OUT_PATH, W, H
    ap = argparse.ArgumentParser()
    ap.add_argument("--tree", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--size", default="1440x900", help="SVG canvas WxH")
    ap.add_argument("--bg", default="#101018",
                    help="SVG backdrop color (use 'none' for transparent)")
    args = ap.parse_args()
    w_s, h_s = args.size.lower().split("x")
    W = int(w_s); H = int(h_s)
    TREE_PATH = args.tree
    OUT_PATH = args.out

    tree = json.load(open(TREE_PATH))
    root_rect = tree["rect"]
    dx, dy = root_rect["x"], root_rect["y"]
    def shift(n):
        n["rect"]["x"] -= dx
        n["rect"]["y"] -= dy
        for c in n.get("children", []):
            shift(c)
    shift(tree)

    defs = []
    body = []
    if args.bg and args.bg.lower() != "none":
        body.append(f'<rect x="0" y="0" width="{W}" height="{H}" fill="{args.bg}"/>')
    render_node(tree, defs, body)

    svg = (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" '
        f'viewBox="0 0 {W} {H}">'
        f'<defs>{"".join(defs)}</defs>'
        f'{"".join(body)}'
        f'</svg>'
    )
    out_dir = os.path.dirname(OUT_PATH)
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)
    with open(OUT_PATH, "w") as f:
        f.write(svg)
    print(f"Wrote {OUT_PATH}: {os.path.getsize(OUT_PATH):,} bytes, {len(defs)} gradients")

if __name__ == "__main__":
    main()
