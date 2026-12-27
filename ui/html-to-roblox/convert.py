"""
convert.py: turns the tree.json of extract.py into one LocalScript that builds the screen with Instance.new.
MIT licence, see ../../LICENSE.md.
"""
import argparse
import json
import math
import os
import re
from collections import OrderedDict

TREE_PATH = None
OUT_PATH = None
VIEWPORT_W = 1440
VIEWPORT_H = 900
SCREENGUI_NAME = "ConvertedPanel"
TRANSPARENT_ROOT = False
STRIP_BG_FRAMES = False
INFER_LAYOUTS = False
INFLATE_TEXT_ROWS = False
ROOT_FIT = "pin"
DISPLAY_ORDER = 20
TEXT_MODE = "scaled"
STROKE_MODE = "contextual"
CLIP_MODE = "frame"
SHADOW_MODE = "hard"
SHADOW_WRAP_OWNERS = False
GRADIENT_OKLAB_MIDPOINTS = 0
ASSET_MANIFEST = {}


BUILDER_ICONS_ASSET = (
    "rbxasset://LuaPackages/Packages/_Index/BuilderIcons/"
    "BuilderIcons/BuilderIcons.json"
)


import json as _json
import os as _os

_ICON_LIB_PATH = _os.path.join(_os.path.dirname(_os.path.abspath(__file__)),
                                "icon_library.json")
try:
    with open(_ICON_LIB_PATH, "r", encoding="utf-8") as _f:
        _ICON_LIB = _json.load(_f)
except Exception as _e:
    _ICON_LIB = {"icons": [], "recommendedDefaults": {}}
    print("WARN: icon_library.json not loaded ({}): {}".format(_ICON_LIB_PATH, _e))

BUILDER_ICONS_LIGATURES = {
    icon["name"]: (icon.get("filled", False), icon.get("verified", "by_dictionary"))
    for icon in _ICON_LIB.get("icons", [])
    if icon.get("type") == "builder_icon"
}

TWEMOJI_COLOR_CODEPOINTS = {
    int(icon["codepoint"], 16): icon
    for icon in _ICON_LIB.get("icons", [])
    if icon.get("type") == "twemoji_color" and icon.get("codepoint")
}

BMP_GLYPH_CODEPOINTS = {
    int(icon["codepoint"], 16): icon
    for icon in _ICON_LIB.get("icons", [])
    if icon.get("type") == "bmp_font_glyph" and icon.get("codepoint")
}

KNOWN_TOFU_CODEPOINTS = {
    int(icon["codepoint"], 16): icon
    for icon in _ICON_LIB.get("icons", [])
    if icon.get("type") == "tofu" and icon.get("codepoint")
}

TOFU_ASCII_FALLBACK = {
    0x2715: "X",
    0x2716: "X",
    0x2B22: "R$",
    0x1F48E: "",
    0x1F95A: "",
    0x1FA99: "",
}

SEMANTIC_TO_ICON_ID = {
    k: v for k, v in _ICON_LIB.get("recommendedDefaults", {}).items()
    if not k.startswith("_")
}

ICON_BY_ID = {icon["id"]: icon for icon in _ICON_LIB.get("icons", [])}

BUILDER_ICON_MAP = {
    "chevron-left":     ("chevron-small-left",   False),
    "chevron-right":    ("chevron-small-right",  False),
    "chevron-up":       ("chevron-small-up",     False),
    "chevron-down":     ("chevron-small-down",   False),
    "play":             ("play-large",           True),
    "pause":            ("pause-large",          True),
    "arrow-right":      ("arrow-medium-right",   False),
    "arrow-left":       ("arrow-medium-left",    False),
    "arrow-up":         ("arrow-medium-up",      False),
    "arrow-down":       ("arrow-medium-down",    False),
    "check":            ("check",                False),
    "close":            ("x",                    False),
    "x":                ("x",                    False),
    "gear":             ("gear",                 False),
    "settings":         ("gear",                 True),
    "bell":             ("bell",                 False),
    "bag":              ("shopping-basket",      True),
    "lock":             ("lock-closed",          True),
    "flame":            ("flame",                True),
    "fire":             ("flame",                True),
    "crown":            ("crown",                True),
    "star":             ("star",                 False),
    "coin":             ("diamond",              False),
    "plus":             ("plus-large",           True),
    "minus":            ("minus-large",          True),
    "trash":            ("trash-can",            True),
    "heart":            ("heart",                False),
    "search":           ("magnifying-glass",     False),
    "refresh":          ("arrow-rotate-right",   False),
}


def lua_string_safe_unicode(s):
    if s is None:
        s = ""
    parts = []
    buf = []
    for ch in s:
        cp = ord(ch)
        if cp in TOFU_ASCII_FALLBACK:
            subst = TOFU_ASCII_FALLBACK[cp]
            if subst:
                buf.append(subst)
            continue
        if cp in KNOWN_TOFU_CODEPOINTS:
            print("WARN: stripping tofu codepoint U+{:04X} from emitted string".format(cp))
            continue
        if cp < 0x80:
            buf.append(ch)
        else:
            if buf:
                parts.append('"' + ''.join(buf)
                             .replace("\\", "\\\\")
                             .replace('"', '\\"')
                             .replace("\n", "\\n") + '"')
                buf = []
            parts.append("utf8.char({})".format(cp))
    if buf:
        parts.append('"' + ''.join(buf)
                     .replace("\\", "\\\\")
                     .replace('"', '\\"')
                     .replace("\n", "\\n") + '"')
    if not parts:
        return '""'
    if len(parts) == 1:
        return parts[0]
    return "(" + " .. ".join(parts) + ")"


def match_geometric_icons(tree, root_area):
    root_w = tree["rect"]["w"]
    root_h = tree["rect"]["h"]

    TEXT_TO_ICON = [
        ("LOCKED", "lock"),
        ("BEST",   "star"),
    ]

    def walk(n, parent=None, ancestors=None):
        ancestors = ancestors or []
        if n.get("isIconPlaceholder"):
            styles = n.get("styles") or {}
            r = n["rect"]
            rw, rh = r["w"], r["h"]
            rel_x = (r["x"] - tree["rect"]["x"]) / root_w if root_w else 0
            rel_y = (r["y"] - tree["rect"]["y"]) / root_h if root_h else 0
            shape = styles.get("iconShape")

            in_locked_ctx = False
            for anc in ancestors:
                a_styles = anc.get("styles") or {}
                if (a_styles.get("opacity") or 1) < 0.95:
                    in_locked_ctx = True
                    break
            if parent and not in_locked_ctx:
                pbg = (parent.get("styles") or {}).get("bg") or {}
                a = pbg.get("a", 0)
                rgb_max = max(pbg.get("r", 0), pbg.get("g", 0), pbg.get("b", 0))
                if 0.1 < a < 0.6 and rgb_max < 60:
                    in_locked_ctx = True

            name = None
            if shape == "close-x":
                name = "close"
            elif in_locked_ctx and rw <= 30 and rh <= 30:
                name = "lock"
            elif rw <= 18 and rh <= 18 and rel_x < 0.12 and rel_y < 0.15:
                parent_has_text = False
                if parent:
                    parent_has_text = bool(parent.get("text") or parent.get("richText"))
                    if not parent_has_text:
                        for s in (parent.get("children") or []):
                            if s is n:
                                continue
                            if s.get("text") or s.get("richText"):
                                parent_has_text = True
                                break
                if not parent_has_text:
                    name = "chevron-left"
            elif rw <= 24 and rh <= 24 and rel_x > 0.85 and rel_y < 0.15:
                name = "gear" if rel_x > 0.93 else "bell"

            def scan_text(txt):
                if not txt:
                    return None
                t = txt.upper()
                for key, icon in TEXT_TO_ICON:
                    if key in t:
                        return icon
                return None

            if not name and parent:
                name = scan_text(parent.get("text") or parent.get("richText") or "")
                if not name:
                    for s in (parent.get("children") or []):
                        if s is n:
                            continue
                        name = scan_text(s.get("text") or s.get("richText") or "")
                        if name:
                            break
                        for gc in (s.get("children") or []):
                            name = scan_text(gc.get("text") or gc.get("richText") or "")
                            if name:
                                break
                        if name:
                            break

            if name:
                n["iconName"] = name
        next_ancestors = ancestors + [n]
        for c in n.get("children") or []:
            walk(c, n, next_ancestors)
    walk(tree)


GOTHAM_FAMILY    = "rbxasset://fonts/families/GothamSSm.json"
ROBOTO_MONO      = "rbxasset://fonts/families/RobotoMono.json"
MERRIWEATHER     = "rbxasset://fonts/families/Merriweather.json"
SOURCE_SANS_PRO  = "rbxasset://fonts/families/SourceSansPro.json"
LUCKIEST_GUY     = "rbxasset://fonts/families/LuckiestGuy.json"
FREDOKA_ONE      = "rbxasset://fonts/families/FredokaOne.json"

FAMILY_WEIGHT_CUTS = {
    GOTHAM_FAMILY:   {200, 300, 400, 500, 600, 700, 800, 900, 100},
    ROBOTO_MONO:     {200, 300, 400, 500, 600, 700, 100},
    MERRIWEATHER:    {300, 400, 700, 900},
    SOURCE_SANS_PRO: {200, 300, 400, 600, 700, 900},
}

def family_for(css_family):
    if not css_family:
        return GOTHAM_FAMILY
    tokens = [t.strip().strip('"').strip("'").lower()
              for t in css_family.split(",")]
    for t in tokens:
        if "mono" in t or t in ("jetbrains mono", "roboto mono", "space mono",
                                 "menlo", "consolas", "courier"):
            return ROBOTO_MONO
        if t in ("merriweather", "georgia", "cambria") or \
           ("serif" in t and t != "sans-serif"):
            return MERRIWEATHER
        if t in ("source sans 3", "source sans pro", "sourcesans", "sourcesanspro"):
            return SOURCE_SANS_PRO
        if t in ("luckiest guy", "luckiestguy"):
            return LUCKIEST_GUY
        if t in ("lilita one", "lilitaone", "fredoka one", "fredokaone", "fredoka"):
            return FREDOKA_ONE
        if t in ("montserrat", "inter", "gotham", "gothamssm", "-apple-system",
                 "blinkmacsystemfont", "segoe ui", "system-ui", "roboto",
                 "helvetica", "arial", "sans-serif"):
            return GOTHAM_FAMILY
    return GOTHAM_FAMILY

WEIGHT_NUM_TO_NAME = {
    100: "Thin", 200: "ExtraLight", 300: "Light", 400: "Regular",
    500: "Medium", 600: "SemiBold", 700: "Bold", 800: "ExtraBold", 900: "Heavy",
}

def weight_for(node_weight_str, family=None):
    try:
        w = int(node_weight_str)
    except Exception:
        w = 400
    available = FAMILY_WEIGHT_CUTS.get(family) if family else None
    if available and w not in available:
        w = min(available, key=lambda av: (abs(av - w), -av))
    return WEIGHT_NUM_TO_NAME.get(w, "Regular")


def lua_num(v):
    if v == int(v):
        return str(int(v))
    return ("{:.4f}".format(v)).rstrip("0").rstrip(".")

def lua_udim2_scale(xs, ys):
    return "UDim2.fromScale({}, {})".format(lua_num(xs), lua_num(ys))

def lua_udim2_size(parent_w, parent_h, rect_w, rect_h):
    SMALL = 2.0
    small_w = rect_w < SMALL
    small_h = rect_h < SMALL
    if small_w and small_h:
        return "UDim2.fromOffset({}, {})".format(
            max(1, int(round(rect_w))), max(1, int(round(rect_h))))
    if small_w:
        hs = rect_h / parent_h if parent_h else 0
        return "UDim2.new(0, {}, {}, 0)".format(
            max(1, int(round(rect_w))), lua_num(hs))
    if small_h:
        ws = rect_w / parent_w if parent_w else 0
        return "UDim2.new({}, 0, 0, {})".format(
            lua_num(ws), max(1, int(round(rect_h))))
    ws = rect_w / parent_w if parent_w else 0
    hs = rect_h / parent_h if parent_h else 0
    return "UDim2.fromScale({}, {})".format(lua_num(ws), lua_num(hs))

def lua_udim2(xs, xo, ys, yo):
    if xo == 0 and yo == 0:
        return lua_udim2_scale(xs, ys)
    if xs == 0 and ys == 0:
        return "UDim2.fromOffset({}, {})".format(int(xo), int(yo))
    return "UDim2.new({}, {}, {}, {})".format(
        lua_num(xs), int(xo), lua_num(ys), int(yo)
    )

def lua_color3_rgb(r, g, b):
    return "Color3.fromRGB({}, {}, {})".format(int(round(r)), int(round(g)), int(round(b)))


def _srgb_to_linear(c):
    c = c / 255.0
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4

def _linear_to_srgb(c):
    if c <= 0.0:
        return 0
    if c >= 1.0:
        return 255
    v = c * 12.92 if c <= 0.0031308 else 1.055 * (c ** (1 / 2.4)) - 0.055
    return int(round(255 * v))

def _srgb_to_oklab(r, g, b):
    rl = _srgb_to_linear(r)
    gl = _srgb_to_linear(g)
    bl = _srgb_to_linear(b)
    L = 0.4122214708 * rl + 0.5363325363 * gl + 0.0514459929 * bl
    M = 0.2119034982 * rl + 0.6806995451 * gl + 0.1073969566 * bl
    S = 0.0883024619 * rl + 0.2817188376 * gl + 0.6299787005 * bl
    L_, M_, S_ = L ** (1/3) if L > 0 else 0, M ** (1/3) if M > 0 else 0, S ** (1/3) if S > 0 else 0
    return (
        0.2104542553 * L_ + 0.7936177850 * M_ - 0.0040720468 * S_,
        1.9779984951 * L_ - 2.4285922050 * M_ + 0.4505937099 * S_,
        0.0259040371 * L_ + 0.7827717662 * M_ - 0.8086757660 * S_,
    )

def _oklab_to_srgb(L, a, b):
    l_ = L + 0.3963377774 * a + 0.2158037573 * b
    m_ = L - 0.1055613458 * a - 0.0638541728 * b
    s_ = L - 0.0894841775 * a - 1.2914855480 * b
    l, m, s = l_ ** 3, m_ ** 3, s_ ** 3
    r = +4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
    g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
    bb = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    return _linear_to_srgb(r), _linear_to_srgb(g), _linear_to_srgb(bb)

def _oklab_mix(c1, c2, t):
    L1, a1, b1 = _srgb_to_oklab(c1["r"], c1["g"], c1["b"])
    L2, a2, b2 = _srgb_to_oklab(c2["r"], c2["g"], c2["b"])
    r, g, b = _oklab_to_srgb(L1 + (L2 - L1) * t,
                             a1 + (a2 - a1) * t,
                             b1 + (b2 - b1) * t)
    a = c1.get("a", 1.0) + (c2.get("a", 1.0) - c1.get("a", 1.0)) * t
    return {"r": r, "g": g, "b": b, "a": a}

def inject_oklab_midpoints(stops, positions, n_per_pair=2):
    if n_per_pair <= 0 or len(stops) < 2:
        return stops, positions
    n = len(stops)
    pos_filled = []
    for i, p in enumerate(positions):
        pos_filled.append(p if p is not None else (i / max(1, n - 1)))
    new_stops = [stops[0]]
    new_positions = [pos_filled[0]]
    for i in range(len(stops) - 1):
        c1, c2 = stops[i], stops[i + 1]
        p1, p2 = pos_filled[i], pos_filled[i + 1]
        for k in range(1, n_per_pair + 1):
            t = k / (n_per_pair + 1)
            new_stops.append(_oklab_mix(c1, c2, t))
            new_positions.append(p1 + (p2 - p1) * t)
        new_stops.append(c2)
        new_positions.append(p2)
    return new_stops, new_positions

def lua_vec2(x, y):
    if x == 0 and y == 0:
        return "Vector2.zero"
    return "Vector2.new({}, {})".format(lua_num(x), lua_num(y))

def lua_string(s):
    if s is None:
        s = ""
    if all(ord(ch) < 0x80 for ch in s):
        escaped = (s.replace("\\", "\\\\")
                    .replace('"', '\\"')
                    .replace("\n", "\\n")
                    .replace("\r", "\\r")
                    .replace("\t", "\\t"))
        return '"{}"'.format(escaped)
    return lua_string_safe_unicode(s)


def parse_any_color(s):
    if not s:
        return None
    s = s.strip()
    if s.startswith("#"):
        h = s[1:]
        if len(h) == 3:
            h = "".join(c * 2 for c in h)
        if len(h) == 6:
            return {"r": int(h[0:2], 16), "g": int(h[2:4], 16), "b": int(h[4:6], 16), "a": 1.0}
    if s.startswith("rgb"):
        import re
        m = re.match(r"rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?\)", s)
        if m:
            return {"r": int(m.group(1)), "g": int(m.group(2)), "b": int(m.group(3)),
                    "a": float(m.group(4)) if m.group(4) else 1.0}
    return None


def _has_text_or_icon_descendant(node):
    if node.get("text") or node.get("richText") or node.get("isIconPlaceholder"):
        return True
    for c in node.get("children") or []:
        if _has_text_or_icon_descendant(c):
            return True
    return False

def strip_decorative_bgs(node, root_area):
    styles = node.get("styles") or {}
    if (not node.get("text") and not node.get("richText")
        and not node.get("isIconPlaceholder")
        and not _has_text_or_icon_descendant(node)
        and node["rect"]["w"] * node["rect"]["h"] >= 0.30 * root_area):
        styles["bg"] = {"r": 0, "g": 0, "b": 0, "a": 0}
        styles["bgGrad"] = None
        node["styles"] = styles
    for c in node.get("children") or []:
        strip_decorative_bgs(c, root_area)

def inflate_text_rows(node):
    if node.get("text") and len(node["text"]) > 40:
        styles = node.get("styles") or {}
        fs = styles.get("fontSize") or 14
        text_len = len(node["text"])
        rect = node["rect"]
        avg_glyph_w = fs * 0.55
        line_h = fs * 1.25
        chars_per_line = max(1, int(rect["w"] / avg_glyph_w))
        needed_lines = (text_len + chars_per_line - 1) // chars_per_line
        needed_h = int(needed_lines * line_h + 4)
        if rect["h"] < needed_h:
            rect["h"] = needed_h
    for c in node.get("children") or []:
        inflate_text_rows(c)

def _layout_extras(layout):
    flex_mode = layout.get("flexMode")
    main_align = layout.get("mainAlign")
    wraps = layout.get("wraps", False)
    if not (flex_mode or main_align or wraps):
        return ""
    parts = []
    parts.append(lua_string(flex_mode) if flex_mode else "nil")
    if main_align or wraps:
        parts.append(lua_string(main_align) if main_align else "nil")
    if wraps:
        parts.append("true")
    return ", " + ", ".join(parts)


def _detect_wraps(node, kids, dir_is_h):
    styles = node.get("styles") or {}
    flex_wrap = (styles.get("flexWrap") or "nowrap").lower()
    if flex_wrap in ("nowrap", ""): return False
    if not kids: return False
    axis = "y" if dir_is_h else "x"
    coords = sorted(k["rect"][axis] for k in kids)
    buckets = 1
    for prev, curr in zip(coords, coords[1:]):
        if curr - prev > 4:
            buckets += 1
    return buckets >= 2


def infer_layouts(node):
    styles = node.get("styles") or {}
    kids = node.get("children") or []
    justify = styles.get("justify", "")
    display = styles.get("display")
    gap = styles.get("gap") or 0
    is_flex_grid = display in ("flex", "grid")
    grid_single_axis_ok = True
    if display == "grid" and kids:
        ys = [k["rect"]["y"] for k in kids]
        xs = [k["rect"]["x"] for k in kids]
        grid_single_axis_ok = (max(ys) - min(ys) < 2) or (max(xs) - min(xs) < 2)
    text_pill_nav = False
    if gap == 0 and len(kids) >= 3 and display == "flex":
        all_textish = all((k.get("text") or k.get("richText")) for k in kids)
        heights = [k["rect"]["h"] for k in kids]
        uniform_h = max(heights) - min(heights) < 2 if heights else False
        if all_textish and uniform_h:
            dir_is_h_probe = styles.get("flexDir", "row").startswith("row")
            sorted_probe = sorted(kids, key=lambda k: k["rect"]["x" if dir_is_h_probe else "y"])
            pgs = []
            for a, b in zip(sorted_probe, sorted_probe[1:]):
                if dir_is_h_probe:
                    pgs.append(b["rect"]["x"] - (a["rect"]["x"] + a["rect"]["w"]))
                else:
                    pgs.append(b["rect"]["y"] - (a["rect"]["y"] + a["rect"]["h"]))
            if pgs and min(pgs) > 0 and (max(pgs) - min(pgs)) <= 4:
                text_pill_nav = True
                gap = int(round(sum(pgs) / len(pgs)))

    min_kids = 2 if (display == "flex" and gap > 0 and len(kids) >= 2) else 3
    is_space_distributed = justify in ("space-between", "space-around", "space-evenly")
    flex_mode = None
    if is_space_distributed and is_flex_grid and grid_single_axis_ok and len(kids) >= 2:
        flex_mode = {
            "space-between": "SpaceBetween",
            "space-around":  "SpaceAround",
            "space-evenly":  "SpaceEvenly",
        }[justify]

    if flex_mode is not None:
        node_w = (node["rect"]["w"] or 0) or 1
        node_h = (node["rect"]["h"] or 0) or 1
        dir_is_h = styles.get("flexDir", "row").startswith("row")
        cross_w_threshold = 0.9
        has_full_axis_child = False
        for k in kids:
            kw = k["rect"]["w"] or 0
            kh = k["rect"]["h"] or 0
            if dir_is_h and (kw / node_w) > cross_w_threshold:
                has_full_axis_child = True
                break
            if (not dir_is_h) and (kh / node_h) > cross_w_threshold:
                has_full_axis_child = True
                break
        if not has_full_axis_child:
            sorted_kids = sorted(kids, key=lambda k: k["rect"]["x" if dir_is_h else "y"])
            node["_layout"] = {
                "dir": "H" if dir_is_h else "V",
                "padding": 0,
                "crossAlign": styles.get("alignItems", "stretch"),
                "flexMode": flex_mode,
                "wraps": _detect_wraps(node, sorted_kids, dir_is_h),
            }
            node["children"] = sorted_kids
        else:
            flex_mode = None

    elif (is_flex_grid
          and (styles.get("flexWrap") or "nowrap").lower() == "wrap"
          and gap > 0
          and len(kids) >= min_kids):
        dir_is_h = styles.get("flexDir", "row").startswith("row")
        cross_axis = "y" if dir_is_h else "x"
        main_axis = "x" if dir_is_h else "y"
        sorted_by_cross = sorted(kids, key=lambda k: k["rect"][cross_axis])
        rows = [[sorted_by_cross[0]]]
        for k in sorted_by_cross[1:]:
            if abs(k["rect"][cross_axis] - rows[-1][0]["rect"][cross_axis]) <= 2:
                rows[-1].append(k)
            else:
                rows.append([k])
        if len(rows) >= 2:
            sorted_kids = []
            for row in rows:
                sorted_kids.extend(sorted(row, key=lambda k: k["rect"][main_axis]))
            pad = int(round(gap))
            if abs(pad) <= 40:
                node["_layout"] = {
                    "dir": "H" if dir_is_h else "V",
                    "padding": pad,
                    "crossAlign": styles.get("alignItems", "stretch"),
                    "wraps": True,
                }
                node["children"] = sorted_kids

    elif (is_flex_grid
        and grid_single_axis_ok
        and (gap > 0 or text_pill_nav)
        and len(kids) >= min_kids):
        dir_is_h = styles.get("flexDir", "row").startswith("row")
        sorted_kids = sorted(kids, key=lambda k: k["rect"]["x" if dir_is_h else "y"])
        gaps = []
        for a, b in zip(sorted_kids, sorted_kids[1:]):
            if dir_is_h:
                gap = b["rect"]["x"] - (a["rect"]["x"] + a["rect"]["w"])
            else:
                gap = b["rect"]["y"] - (a["rect"]["y"] + a["rect"]["h"])
            gaps.append(gap)
        if gaps and (max(gaps) - min(gaps) <= 2):
            pad = int(round(sorted(gaps)[len(gaps)//2]))
            if abs(pad) <= 40:
                main_align = None
                if justify in ("center", "flex-end", "end", "right"):
                    main_align = "center" if justify == "center" else "flex-end"
                elif justify in ("", "normal", "flex-start", "start"):
                    n = node["rect"]["w"] if dir_is_h else node["rect"]["h"]
                    kid_span = sum(
                        (k["rect"]["w"] if dir_is_h else k["rect"]["h"])
                        for k in sorted_kids
                    )
                    total_gap = abs(pad) * max(0, len(sorted_kids) - 1)
                    if n and (kid_span + total_gap) >= n - 5:
                        main_align = "center"
                node["_layout"] = {
                    "dir": "H" if dir_is_h else "V",
                    "padding": pad,
                    "crossAlign": styles.get("alignItems", "stretch"),
                    "mainAlign": main_align,
                    "wraps": _detect_wraps(node, sorted_kids, dir_is_h),
                }
                node["children"] = sorted_kids
                if dir_is_h:
                    for k in sorted_kids:
                        ks = k.get("styles") or {}
                        kbg = ks.get("bg") or {}
                        has_text = bool(k.get("text") or k.get("richText"))
                        has_bg = kbg.get("a", 0) > 0.5
                        cr = ks.get("cornerRadius") or 0
                        if has_text and has_bg and cr >= 4:
                            k["_pillFitContent"] = True
    if (not node.get("_layout")
        and is_flex_grid
        and len(kids) >= 4
        and justify not in ("space-between", "space-around", "space-evenly")):
        ws = [k["rect"]["w"] for k in kids]
        hs = [k["rect"]["h"] for k in kids]
        if (ws and hs
            and (max(ws) - min(ws) <= 8)
            and (max(hs) - min(hs) <= 8)):
            cell_w = int(round(sum(ws) / len(ws)))
            cell_h = int(round(sum(hs) / len(hs)))
            ys_sorted = sorted(kids, key=lambda k: k["rect"]["y"])
            rows = [[ys_sorted[0]]]
            for k in ys_sorted[1:]:
                prev_y = rows[-1][-1]["rect"]["y"]
                if k["rect"]["y"] - prev_y > cell_h * 0.5:
                    rows.append([k])
                else:
                    rows[-1].append(k)
            non_last_counts = {len(r) for r in rows[:-1]} if len(rows) > 1 else set()
            last_count = len(rows[-1])
            max_cols = max((len(r) for r in rows), default=0)
            grid_ok = (
                len(rows) >= 2
                and max_cols >= 2
                and (len(non_last_counts) <= 1)
                and (not non_last_counts or last_count <= next(iter(non_last_counts)))
            )
            if grid_ok:
                pad_x_samples = []
                for row in rows:
                    rs = sorted(row, key=lambda k: k["rect"]["x"])
                    for a, b in zip(rs, rs[1:]):
                        pad_x_samples.append(b["rect"]["x"] - (a["rect"]["x"] + a["rect"]["w"]))
                pad_y_samples = []
                for r1, r2 in zip(rows, rows[1:]):
                    y1 = max(k["rect"]["y"] + k["rect"]["h"] for k in r1)
                    y2 = min(k["rect"]["y"] for k in r2)
                    pad_y_samples.append(y2 - y1)
                pad_x = int(round(sum(pad_x_samples) / len(pad_x_samples))) if pad_x_samples else 0
                pad_y = int(round(sum(pad_y_samples) / len(pad_y_samples))) if pad_y_samples else 0
                sorted_all = []
                for row in rows:
                    sorted_all.extend(sorted(row, key=lambda k: k["rect"]["x"]))
                container_w = node["rect"]["w"] or 1
                container_h = node["rect"]["h"] or 1
                pad_x_v = max(0, pad_x)
                pad_y_v = max(0, pad_y)
                pad_x_scale = pad_x_v / container_w
                pad_y_scale = pad_y_v / container_h
                n_rows = len(rows)
                cell_w_scale = (1.0 - pad_x_scale * (max_cols - 1)) / max_cols
                cell_h_scale_natural = cell_h / container_h
                cell_h_scale_max = (1.0 - pad_y_scale * (n_rows - 1)) / (n_rows + 0.5)
                if (node.get("styles") or {}).get("overflowScroll"):
                    cell_h_scale = cell_h_scale_natural
                else:
                    cell_h_scale = min(cell_h_scale_natural, cell_h_scale_max)
                node["_gridLayout"] = {
                    "cellWScale": cell_w_scale,
                    "cellHScale": cell_h_scale,
                    "padX": pad_x_v, "padY": pad_y_v,
                    "maxCols": max_cols,
                }
                node["children"] = sorted_all
    own_styles = styles
    own_bg = own_styles.get("bg") or {}
    own_text = node.get("text") or node.get("richText") or ""
    own_text_visible = re.sub(r"<[^>]+>", "", own_text) if "<" in own_text else own_text
    own_cr = own_styles.get("cornerRadius") or 0
    own_rect = node.get("rect") or {}
    own_w = own_rect.get("w", 0) or 0
    own_h = own_rect.get("h", 0) or 0
    own_bw = own_styles.get("borderW") or 0
    own_bc = own_styles.get("borderColor") or {}
    has_opaque_bg = own_bg.get("a", 0) > 0.5
    has_visible_border = own_bw > 0 and own_bc.get("a", 0) > 0.5
    own_aspect = (own_w / own_h) if own_h > 0 else 0
    is_super_wide = own_aspect > 4.5
    if (not node.get("_pillFitContent")
        and own_text
        and (has_opaque_bg or has_visible_border)
        and own_cr >= 4
        and own_h > 0 and own_w > 0
        and own_h < 50
        and own_w < 300
        and not is_super_wide
        and len(own_text_visible) <= 40):
        node["_pillFitContent"] = True

    if styles.get("overflowHidden") and (styles.get("cornerRadius") or 0) > 0:
        parent_cr = styles["cornerRadius"]
        inset_cr = max(2, int(parent_cr - 6))
        for child in kids:
            cn = child.get("name") or ""
            if cn.endswith("Before") or cn.endswith("After"):
                continue
            cs = child.get("styles") or {}
            existing = cs.get("cornerRadius") or 0
            if existing == 0 or existing >= parent_cr:
                child["_inheritedCornerRadius"] = inset_cr

    if (styles.get("overflowHidden")
        and (styles.get("cornerRadius") or 0) > 0
        and len(kids) >= 2):
        parent_cr = styles["cornerRadius"]
        parent_bg = styles.get("bg") or {}
        top_child = kids[0]
        bot_child = kids[1]
        tc_styles = top_child.get("styles") or {}
        tc_bg = tc_styles.get("bg") or {}
        bc_styles = bot_child.get("styles") or {}
        bc_bg = bc_styles.get("bg") or {}
        grad_gc = None
        overlay_gc = None
        for gc in (top_child.get("children") or []):
            gcs = gc.get("styles") or {}
            gcgrad = gcs.get("bgGrad") or {}
            gcbg = gcs.get("bg") or {}
            if len(gcgrad.get("colors") or []) >= 2 and grad_gc is None:
                grad_gc = gc
                continue
            if (gcbg.get("a", 0) > 0.05 and gcbg.get("a", 0) < 0.6
                and max(gcbg.get("r", 0), gcbg.get("g", 0), gcbg.get("b", 0)) < 60):
                overlay_gc = gc
        bot_color = None
        if bc_bg.get("a", 0) > 0.5:
            bot_color = {"r": bc_bg["r"], "g": bc_bg["g"], "b": bc_bg["b"]}
        elif parent_bg.get("a", 0) > 0.5:
            bot_color = {"r": parent_bg["r"], "g": parent_bg["g"], "b": parent_bg["b"]}
        if (grad_gc is not None
            and tc_bg.get("a", 0) < 0.2
            and bot_color is not None):
            parent_h = node["rect"]["h"] or 1
            top_bottom_y = (top_child["rect"]["y"] + top_child["rect"]["h"]
                            - node["rect"]["y"]) / parent_h
            split = max(0.05, min(0.95, top_bottom_y))
            ggrad = (grad_gc.get("styles") or {}).get("bgGrad") or {}
            stops = ggrad.get("colors") or []
            art_top = stops[0]
            art_bot = stops[-1]
            if overlay_gc is not None:
                overlay_gc["_inheritedCornerRadius"] = parent_cr
                ov_bg = overlay_gc.get("styles", {}).get("bg") or {}
                if ov_bg.get("a", 0) > 0:
                    ov_bg["a"] = max(ov_bg["a"], 0.70)
                    overlay_gc["styles"]["bg"] = ov_bg
                card_rect = node["rect"]
                shift_top = (top_child["rect"]["y"] or 0) - (card_rect["y"] or 0)
                photo_h = (top_child["rect"]["h"] or 0) + shift_top
                top_child["rect"]["x"] = card_rect["x"]
                top_child["rect"]["y"] = card_rect["y"]
                top_child["rect"]["w"] = card_rect["w"]
                top_child["rect"]["h"] = photo_h

                if top_child.get("styles") is None:
                    top_child["styles"] = {}
                top_child["styles"]["overflowHidden"] = True

                overlay_gc["rect"]["x"] = card_rect["x"]
                overlay_gc["rect"]["y"] = card_rect["y"]
                overlay_gc["rect"]["w"] = card_rect["w"]
                overlay_gc["rect"]["h"] = photo_h + parent_cr
            node["_recipe17"] = {
                "cornerRadius": parent_cr,
                "artTop": art_top,
                "artBot": art_bot,
                "botColor": bot_color,
                "split": split,
                "rotation": 90,
            }
            top_child["_suppressBg"] = True
            grad_gc["_suppressBg"] = True
            grad_gc["_suppressGradient"] = True
            if bc_bg.get("a", 0) > 0.5:
                bot_child["_suppressBg"] = True

    for c in kids:
        infer_layouts(c)


INDENT = "    "

class LuaEmitter:
    def __init__(self):
        self.lines = []
        self.var_counter = 0
        self.depth = 0

    def write(self, s):
        if not s.strip():
            self.lines.append("")
        else:
            self.lines.append(INDENT * self.depth + s)

    def blank(self):
        self.lines.append("")

    def get_source(self):
        return "\n".join(self.lines) + "\n"

    def new_var(self, hint):
        self.var_counter += 1
        return "_R[{}]".format(self.var_counter)

    def declare_inst(self, var, cls_expr):
        self.write('{} = Instance.new({})'.format(var, cls_expr))


def emit_header(em, screengui_name):
    em.write("--[[")
    em.write("  {}".format(screengui_name))
    em.write("  Auto-generated by convert.py from an HTML page.")
    em.write("  DO NOT EDIT — regenerate via `python3 convert.py` instead.")
    em.write("--]]")
    em.blank()
    em.write("local Players = game:GetService(\"Players\")")
    em.write("local player = Players.LocalPlayer")
    em.write("local playerGui = player:WaitForChild(\"PlayerGui\")")
    em.blank()
    pass
    em.write("local _R = {}")
    em.blank()


def emit_helpers(em):
    helpers = r"""

local WEIGHT_MAP = {
    Light = Enum.FontWeight.Light,
    Regular = Enum.FontWeight.Regular,
    Medium = Enum.FontWeight.Medium,
    SemiBold = Enum.FontWeight.SemiBold,
    Bold = Enum.FontWeight.Bold,
    ExtraBold = Enum.FontWeight.ExtraBold,
    Heavy = Enum.FontWeight.Heavy,
}

local function makeFontFace(family, weight, style)
    return Font.new(family,
        WEIGHT_MAP[weight] or Enum.FontWeight.Regular,
        style or Enum.FontStyle.Normal)
end

local function applyCorner(inst, radius)
    if radius == nil then return end
    local c = Instance.new("UICorner")
    if typeof(radius) == "UDim" then
        c.CornerRadius = radius
    elseif type(radius) == "number" then
        if radius <= 0 then return end
        c.CornerRadius = UDim.new(0, radius)
    else
        return
    end
    c.Parent = inst
end

local function applyStroke(inst, color, thicknessPx, mode, transparency)
    local s = Instance.new("UIStroke")
    s.Color = color
    s.Thickness = thicknessPx or 1
    s.ApplyStrokeMode = mode or Enum.ApplyStrokeMode.Border
    s.LineJoinMode = Enum.LineJoinMode.Round
    if transparency then s.Transparency = transparency end
    s.Parent = inst
    return s
end

local function applyStackedStroke(inst, outerColor, outerThickness, outerMode)
    local outer = applyStroke(inst, outerColor, outerThickness, outerMode or Enum.ApplyStrokeMode.Border)
    local inner = Instance.new("UIStroke")
    inner.Name = "InnerHighlight"
    inner.Color = Color3.new(1, 1, 1)
    inner.Thickness = 1
    inner.Transparency = 0.78
    inner.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    inner.LineJoinMode = Enum.LineJoinMode.Round
    inner.Parent = inst
    return outer, inner
end

local function applyTextSizeConstraint(inst, minPx, maxPx)
    local c = Instance.new("UITextSizeConstraint")
    c.MinTextSize = minPx or 1
    c.MaxTextSize = maxPx or 100
    c.Parent = inst
    return c
end

local function applyGradient(inst, stops, rotationDeg, positions, alphas)
    if (inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox"))
       and inst.Text and inst.Text ~= "" then
        local txt = Instance.new("TextLabel")
        txt.Name = "_TextOverlay"
        txt.Size = UDim2.fromScale(1, 1)
        txt.Position = UDim2.fromScale(0, 0)
        txt.BackgroundTransparency = 1
        txt.BorderSizePixel = 0
        txt.Text = inst.Text
        txt.RichText = inst.RichText
        txt.TextColor3 = inst.TextColor3
        txt.TextSize = inst.TextSize
        txt.TextScaled = inst.TextScaled
        txt.TextWrapped = inst.TextWrapped
        txt.TextXAlignment = inst.TextXAlignment
        txt.TextYAlignment = inst.TextYAlignment
        txt.TextTruncate = inst.TextTruncate
        txt.TextTransparency = inst.TextTransparency
        txt.TextStrokeColor3 = inst.TextStrokeColor3
        txt.TextStrokeTransparency = inst.TextStrokeTransparency
        txt.FontFace = inst.FontFace
        txt.LineHeight = inst.LineHeight
        txt.ZIndex = (inst.ZIndex or 1) + 1
        txt.Active = false
        txt.Parent = inst
        inst.Text = ""
    end
    local g = Instance.new("UIGradient")
    local cs = {}
    local ts = {}
    local anyAlpha = false
    for i, stop in ipairs(stops) do
        local t
        if positions and positions[i] ~= nil then
            t = positions[i]
        else
            t = (i - 1) / math.max(1, #stops - 1)
        end
        table.insert(cs, ColorSequenceKeypoint.new(t, stop))
        if alphas and alphas[i] ~= nil then
            local a = alphas[i]
            if a < 0.999 then anyAlpha = true end
            table.insert(ts, NumberSequenceKeypoint.new(t, 1 - a))
        end
    end
    if cs[1].Time > 0 then
        table.insert(cs, 1, ColorSequenceKeypoint.new(0, cs[1].Value))
        if #ts > 0 then table.insert(ts, 1, NumberSequenceKeypoint.new(0, ts[1].Value)) end
    end
    if cs[#cs].Time < 1 then
        table.insert(cs, ColorSequenceKeypoint.new(1, cs[#cs].Value))
        if #ts > 0 then table.insert(ts, NumberSequenceKeypoint.new(1, ts[#ts].Value)) end
    end
    g.Color = ColorSequence.new(cs)
    if anyAlpha and #ts == #cs then
        g.Transparency = NumberSequence.new(ts)
    end
    g.Rotation = rotationDeg or 0
    g.Parent = inst
    return g
end

local function applyListLayout(inst, dirChar, paddingPx, crossAlign, flexMode, mainAlign, wraps)
    local l = Instance.new("UIListLayout")
    l.FillDirection = (dirChar == "H") and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.Padding = UDim.new(0, paddingPx)
    if wraps then l.Wraps = true end
    local crossMap = {
        center = (dirChar == "H") and Enum.VerticalAlignment.Center or Enum.HorizontalAlignment.Center,
        ["flex-start"] = (dirChar == "H") and Enum.VerticalAlignment.Top or Enum.HorizontalAlignment.Left,
        ["flex-end"] = (dirChar == "H") and Enum.VerticalAlignment.Bottom or Enum.HorizontalAlignment.Right,
        start = (dirChar == "H") and Enum.VerticalAlignment.Top or Enum.HorizontalAlignment.Left,
        ["end"] = (dirChar == "H") and Enum.VerticalAlignment.Bottom or Enum.HorizontalAlignment.Right,
    }
    local mapped = crossMap[crossAlign]
    if mapped then
        if dirChar == "H" then l.VerticalAlignment = mapped
        else l.HorizontalAlignment = mapped end
    end
    if mainAlign then
        local mainMap = {
            center = (dirChar == "H") and Enum.HorizontalAlignment.Center or Enum.VerticalAlignment.Center,
            ["flex-end"] = (dirChar == "H") and Enum.HorizontalAlignment.Right or Enum.VerticalAlignment.Bottom,
        }
        local m = mainMap[mainAlign]
        if m then
            if dirChar == "H" then l.HorizontalAlignment = m
            else l.VerticalAlignment = m end
        end
    end
    if flexMode then
        local flexEnum = {
            SpaceBetween = Enum.UIFlexAlignment.SpaceBetween,
            SpaceAround  = Enum.UIFlexAlignment.SpaceAround,
            SpaceEvenly  = Enum.UIFlexAlignment.SpaceEvenly,
        }
        local f = flexEnum[flexMode]
        if f then
            if dirChar == "H" then l.HorizontalFlex = f
            else l.VerticalFlex = f end
        end
    end
    l.Parent = inst
    return l
end

local function applyGridLayout(inst, cellWScale, cellHScale, padX, padY, maxCols)
    local l = Instance.new("UIGridLayout")
    l.SortOrder = Enum.SortOrder.LayoutOrder
    l.FillDirection = Enum.FillDirection.Horizontal
    l.FillDirectionMaxCells = maxCols or 0
    l.CellSize = UDim2.new(cellWScale, 0, cellHScale, 0)
    l.CellPadding = UDim2.new(0, padX, 0, padY)
    l.Parent = inst
    return l
end

local function applyAspectRatio(inst, ratio, dominantAxis, aspectType)
    local a = Instance.new("UIAspectRatioConstraint")
    a.AspectRatio = ratio
    a.DominantAxis = dominantAxis or Enum.DominantAxis.Width
    a.AspectType = aspectType or Enum.AspectType.ScaleWithParentSize
    a.Parent = inst
    return a
end

local function applyShadow(ownerInst, shadow)
    if not shadow or not shadow.color or shadow.color.a < 0.05 then return end

    local mode = shadow.mode or "hard"
    if mode == "hard" then
        if ownerInst:FindFirstChildWhichIsA("UIStroke") then return end
        local rgbMax = math.max(shadow.color.r, math.max(shadow.color.g, shadow.color.b))
        local rgbMin = math.min(shadow.color.r, math.min(shadow.color.g, shadow.color.b))
        local isColoredGlow = (rgbMax >= 60) and ((rgbMax - rgbMin) >= 60)
        local s = Instance.new("UIStroke")
        s.Name = "ShadowStroke"
        s.Color = Color3.fromRGB(shadow.color.r, shadow.color.g, shadow.color.b)
        s.Thickness = isColoredGlow and 2 or 1
        s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        s.LineJoinMode = Enum.LineJoinMode.Round
        s.Transparency = math.clamp(1.0 - shadow.color.a, 0.35, 0.85)
        s.Parent = ownerInst
        return
    end

    local layers = shadow.layers or 6
    local blur = shadow.blur or 0
    local off_x = shadow.offX or 0
    local off_y = shadow.offY or 0
    local owner_cr = shadow.ownerCornerRadius or 0
    if blur <= 0.5 and (off_x == 0 and off_y == 0) then
        return  -- degenerate
    end
    local parent = ownerInst.Parent
    if not parent then return end

    if blur <= 0.5 then
        local sthick = 0
        local stroke_inst = ownerInst:FindFirstChildOfClass("UIStroke")
        if stroke_inst and stroke_inst.ApplyStrokeMode == Enum.ApplyStrokeMode.Border then
            sthick = stroke_inst.Thickness
        end
        local opos2, osize2, oanc2 = ownerInst.Position, ownerInst.Size, ownerInst.AnchorPoint
        local anc_x_shift = sthick * (2 * oanc2.X - 1)
        local anc_y_shift = sthick * (2 * oanc2.Y - 1)
        local layer = Instance.new("Frame")
        layer.Name = ownerInst.Name .. "_ShadowDrop"
        layer.AnchorPoint = oanc2
        layer.Position = UDim2.new(
            opos2.X.Scale, opos2.X.Offset + off_x + anc_x_shift,
            opos2.Y.Scale, opos2.Y.Offset + off_y + anc_y_shift)
        layer.Size = UDim2.new(
            osize2.X.Scale, osize2.X.Offset + 2 * sthick,
            osize2.Y.Scale, osize2.Y.Offset + 2 * sthick)
        layer.Rotation = ownerInst.Rotation
        layer.BackgroundColor3 = Color3.fromRGB(shadow.color.r, shadow.color.g, shadow.color.b)
        layer.BackgroundTransparency = 1.0 - shadow.color.a
        layer.BorderSizePixel = 0
        layer.ZIndex = ownerInst.ZIndex - 1
        local lc = Instance.new("UICorner")
        if shadow.ownerCornerRadiusScale and shadow.ownerCornerRadiusScale > 0 then
            lc.CornerRadius = UDim.new(shadow.ownerCornerRadiusScale, 0)
        else
            lc.CornerRadius = UDim.new(0, owner_cr + sthick)
        end
        lc.Parent = layer
        layer.Parent = parent
        return
    end

    local opos, osize, oanc = ownerInst.Position, ownerInst.Size, ownerInst.AnchorPoint
    local owner_rot = ownerInst.Rotation

    local ownerW_px = shadow.ownerW or osize.X.Offset
    local ownerH_px = shadow.ownerH or osize.Y.Offset
    if ownerW_px <= 0 then ownerW_px = ownerInst.AbsoluteSize.X end
    if ownerH_px <= 0 then ownerH_px = ownerInst.AbsoluteSize.Y end

    local visible_above = math.max(0, blur - math.abs(off_y)) / 3
    local visible_below = (blur + math.abs(off_y)) / 3
    local visible_sides = blur / 3
    local NORM = 0.5

    local owner_left_o = opos.X.Offset - oanc.X * osize.X.Offset
    local owner_left_s = opos.X.Scale  - oanc.X * osize.X.Scale
    local owner_top_o  = opos.Y.Offset - oanc.Y * osize.Y.Offset
    local owner_top_s  = opos.Y.Scale  - oanc.Y * osize.Y.Scale

    for i = 1, layers do
        local t = i / layers   -- 1/N to 1
        local extend_above = visible_above * t
        local extend_below = visible_below * t
        local extend_side  = visible_sides * t

        local alpha = shadow.color.a * (1 - t) * (1 - t) * NORM
        if alpha < 0.005 then alpha = 0.005 end

        local layer = Instance.new("Frame")
        layer.Name = ownerInst.Name .. "_ShadowLayer" .. i
        layer.AnchorPoint = Vector2.new(0, 0)  -- top-left for predictable positioning
        layer.Position = UDim2.new(
            owner_left_s,
            owner_left_o - extend_side + off_x,
            owner_top_s,
            owner_top_o - extend_above
        )
        layer.Size = UDim2.new(
            osize.X.Scale, osize.X.Offset + extend_side * 2,
            osize.Y.Scale, osize.Y.Offset + extend_above + extend_below
        )
        layer.Rotation = owner_rot
        layer.BackgroundColor3 = Color3.fromRGB(shadow.color.r, shadow.color.g, shadow.color.b)
        layer.BackgroundTransparency = 1.0 - alpha
        layer.BorderSizePixel = 0
        layer.ZIndex = ownerInst.ZIndex - 1 - (layers - i)
        local lc = Instance.new("UICorner")
        if shadow.ownerCornerRadiusScale and shadow.ownerCornerRadiusScale > 0 then
            lc.CornerRadius = UDim.new(shadow.ownerCornerRadiusScale, 0)
        else
            lc.CornerRadius = UDim.new(0, math.floor(owner_cr * (1 + t * 0.3)))
        end
        lc.Parent = layer
        layer.Parent = parent
    end
end

""".strip("\n")
    for line in helpers.split("\n"):
        em.write(line)
    em.blank()


def emit_idempotent_cleanup(em, name):
    pass
    em.write("local _existing = playerGui:FindFirstChild({})".format(lua_string(name)))
    em.write("if _existing then _existing:Destroy() end")
    em.blank()


def emit_screen_gui(em, name):
    em.write("local screenGui = Instance.new(\"ScreenGui\")")
    em.write("screenGui.Name = {}".format(lua_string(name)))
    em.write("screenGui.ResetOnSpawn = false")
    em.write("screenGui.IgnoreGuiInset = true")
    em.write("screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling")
    em.write("screenGui.DisplayOrder = {}".format(DISPLAY_ORDER))
    em.write("screenGui.Enabled = true")
    em.write("screenGui.Parent = playerGui")
    em.blank()


def emit_root(em, viewport_w, viewport_h, transparent, source_bg=None, source_grad=None,
              source_corner=None, source_border_w=None, source_border_color=None):
    em.write("local root = Instance.new(\"Frame\")")
    em.write("root.Name = \"Root\"")

    if ROOT_FIT == "fill":
        em.write("root.Size = UDim2.fromScale(1, 1)")
        em.write("root.Position = UDim2.fromScale(0, 0)")
        em.write("root.AnchorPoint = Vector2.zero")
    elif ROOT_FIT == "fill-with-aspect":
        em.write("root.Size = UDim2.fromScale(1, 1)")
        em.write("root.Position = UDim2.fromScale(0.5, 0.5)")
        em.write("root.AnchorPoint = Vector2.new(0.5, 0.5)")
    else:
        em.write("root.Size = UDim2.fromOffset({}, {})".format(int(viewport_w), int(viewport_h)))
        em.write("root.Position = UDim2.fromScale(0.5, 0.5)")
        em.write("root.AnchorPoint = Vector2.new(0.5, 0.5)")

    has_grad = bool(source_grad and (source_grad.get("colors") or []))
    css_transparent = (bool(source_bg) and (source_bg.get("a") or 0) == 0
                       and not has_grad)
    if has_grad:
        em.write("root.BackgroundColor3 = Color3.new(1, 1, 1)")
    elif source_bg and (source_bg.get("a") or 0) > 0:
        em.write("root.BackgroundColor3 = Color3.fromRGB({}, {}, {})".format(
            int(source_bg.get("r", 0)), int(source_bg.get("g", 0)), int(source_bg.get("b", 0))))
    else:
        em.write("root.BackgroundColor3 = Color3.fromRGB(16, 16, 24)")
    if transparent or css_transparent:
        bgT = 1
    elif source_bg and (source_bg.get("a") or 0) > 0 and not has_grad:
        bgT = max(0, min(1, 1 - source_bg["a"]))
    else:
        bgT = 0
    em.write("root.BackgroundTransparency = {}".format(lua_num(bgT)))
    em.write("root.BorderSizePixel = 0")
    em.write("root.ZIndex = 1")
    em.write("root.Parent = screenGui")

    if source_corner and source_corner > 0:
        em.write("applyCorner(root, {})".format(int(source_corner)))
    if source_border_w and source_border_w > 0 and source_border_color:
        em.write("applyStroke(root, Color3.fromRGB({}, {}, {}), {}, Enum.ApplyStrokeMode.Border)".format(
            int(source_border_color.get("r", 0)), int(source_border_color.get("g", 0)),
            int(source_border_color.get("b", 0)), int(source_border_w)))

    if has_grad:
        stops = source_grad.get("colors") or []
        n = len(stops)
        if n >= 2:
            colors_lit = "{" + ", ".join("Color3.fromRGB({}, {}, {})".format(
                int(s.get("r", 0)), int(s.get("g", 0)), int(s.get("b", 0))) for s in stops) + "}"
            positions_lit = "{" + ", ".join(lua_num(s.get("pos", i / max(n - 1, 1))) for i, s in enumerate(stops)) + "}"
            deg = source_grad.get("deg", 180)
            em.write("applyGradient(root, {}, {}, {})".format(colors_lit, lua_num(deg), positions_lit))

    if ROOT_FIT == "fill-with-aspect":
        em.write("applyAspectRatio(root, {}, Enum.DominantAxis.Width, Enum.AspectType.ScaleWithParentSize)"
                 .format(lua_num(viewport_w / viewport_h)))
        em.write('local content = Instance.new("Frame")')
        em.write('content.Name = "Content"')
        em.write('content.AnchorPoint = Vector2.new(0.5, 0.5)')
        em.write('content.Position = UDim2.fromScale(0.5, 0.5)')
        em.write('content.Size = UDim2.fromScale(1, 1)')
        em.write('content.BackgroundTransparency = 1')
        em.write('content.BorderSizePixel = 0')
        em.write('content.Parent = root')
        em.write('local rootScale = Instance.new("UIScale")')
        em.write('rootScale.Name = "RootScale"')
        em.write('rootScale.Parent = content')
        em.write('local function _updateRootScale()')
        em.write('    local cam = workspace.CurrentCamera')
        em.write('    if cam and cam.ViewportSize.Y > 0 then')
        em.write('        local s = cam.ViewportSize.Y / {}'.format(int(viewport_h)))
        em.write('        rootScale.Scale = s')
        em.write('        content.Size = UDim2.fromScale(1/s, 1/s)')
        em.write('    end')
        em.write('end')
        em.write('_updateRootScale()')
        em.write('if workspace.CurrentCamera then')
        em.write('    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(_updateRootScale)')
        em.write('end')
        pass
        pass
        em.write('root = content')
    elif ROOT_FIT == "pin":
        em.write('require(script.Parent:WaitForChild("ViewportFit")).bind(root)')
    em.blank()


def decide_class(node):
    if node.get("isIconPlaceholder"):
        if node.get("iconName") and node["iconName"] in BUILDER_ICON_MAP:
            return "TextLabel"
        return "ImageLabel"
    tag = node["tag"]
    if tag == "input":
        itype = (node.get("inputType") or "text").lower()
        if itype in ("text", "password", "number", "search", "email", "tel", "url"):
            return "TextBox"
        return "Frame"
    if tag == "img":
        return "ImageLabel"
    styles = node.get("styles") or {}
    if styles.get("overflowScroll"):
        return "ScrollingFrame"
    if tag == "svg-text":
        return "TextLabel"
    if tag in ("svg-circle", "svg-rect", "svg-line", "svg", "g"):
        return "Frame"
    if tag == "button":
        return "TextButton"
    if node.get("text") or node.get("richText"):
        return "TextLabel"
    return "Frame"


def classify_text_shadow_stops(stops):
    if not stops or len(stops) < 4:
        return None, None, stops or []
    def col_eq(a, b):
        if not a or not b:
            return False
        return (abs(a.get("r", 0) - b.get("r", 0)) < 2 and
                abs(a.get("g", 0) - b.get("g", 0)) < 2 and
                abs(a.get("b", 0) - b.get("b", 0)) < 2 and
                abs(a.get("a", 1) - b.get("a", 1)) < 0.05)
    for N in (1, 2, 3, 4):
        cardinal = {(N, 0), (-N, 0), (0, N), (0, -N)}
        diagonal = {(N, N), (-N, N), (N, -N), (-N, -N)}
        ref_color = None
        cardinal_offsets_seen = set()
        for s in stops:
            ox = int(round(s.get("offsetX", 0)))
            oy = int(round(s.get("offsetY", 0)))
            if (ox, oy) in cardinal:
                if ref_color is None:
                    ref_color = s.get("color")
                if col_eq(s.get("color"), ref_color):
                    cardinal_offsets_seen.add((ox, oy))
        if len(cardinal_offsets_seen) < 4:
            continue
        consumed = set()
        for s in stops:
            ox = int(round(s.get("offsetX", 0)))
            oy = int(round(s.get("offsetY", 0)))
            if (ox, oy) in cardinal and col_eq(s.get("color"), ref_color):
                consumed.add(id(s))
            elif (ox, oy) in diagonal and col_eq(s.get("color"), ref_color):
                consumed.add(id(s))
        remaining = [s for s in stops if id(s) not in consumed]
        return N, ref_color, remaining
    return None, None, stops


def emit_text_shadow(em, node, ts, parent_var, parent_rect, layout_order, name_suffix="Shadow"):
    name = (node.get("name") or "node") + name_suffix
    var = em.new_var(name)
    rect = node["rect"]
    styles = node.get("styles") or {}

    rot = styles.get("rotation") or 0
    scale_factor = styles.get("scale") or 1.0
    tx = styles.get("translateX") or 0
    ty = styles.get("translateY") or 0
    has_transform = (abs(scale_factor - 1.0) > 0.005
                     or abs(rot) > 0.01
                     or abs(tx) > 0.01 or abs(ty) > 0.01)

    sx_off = ts.get("offsetX") or 0
    sy_off = ts.get("offsetY") or 0

    em.write('{} = Instance.new("TextLabel")'.format(var))
    em.write('{}.Name = {}'.format(var, lua_string(name)))

    if has_transform:
        cx_frac = (rect["x"] + rect["w"]/2 + tx + sx_off - parent_rect["x"]) / parent_rect["w"] if parent_rect["w"] else 0
        cy_frac = (rect["y"] + rect["h"]/2 + ty + sy_off - parent_rect["y"]) / parent_rect["h"] if parent_rect["h"] else 0
        em.write('{}.Position = {}'.format(var, lua_udim2_scale(cx_frac, cy_frac)))
    else:
        sx_px = rect["x"] + sx_off
        sy_px = rect["y"] + sy_off
        xs = (sx_px - parent_rect["x"]) / parent_rect["w"] if parent_rect["w"] else 0
        ys = (sy_px - parent_rect["y"]) / parent_rect["h"] if parent_rect["h"] else 0
        em.write('{}.Position = {}'.format(var, lua_udim2_scale(xs, ys)))

    em.write('{}.Size = {}'.format(var, lua_udim2_size(
        parent_rect["w"], parent_rect["h"], rect["w"], rect["h"])))
    em.write('{}.AnchorPoint = {}'.format(
        var, "Vector2.new(0.5, 0.5)" if has_transform else "Vector2.zero"))
    em.write('{}.BackgroundTransparency = 1'.format(var))
    em.write('{}.BorderSizePixel = 0'.format(var))
    em.write('{}.ZIndex = 1'.format(var))
    em.write('{}.LayoutOrder = {}'.format(var, layout_order))
    em.write('{}.Text = {}'.format(var, lua_string(node.get("text") or "")))

    sc = ts.get("color") or {}
    em.write('{}.TextColor3 = {}'.format(
        var, lua_color3_rgb(sc.get("r", 0), sc.get("g", 0), sc.get("b", 0))))
    shadow_alpha = sc.get("a", 1.0) if sc else 1.0
    em.write('{}.TextTransparency = {}'.format(var, lua_num(1.0 - shadow_alpha)))

    fam = family_for(styles.get("fontFamily"))
    weight = weight_for(styles.get("fontWeight") or "400", family=fam)
    font_style = (styles.get("fontStyle") or "normal").lower()
    is_italic = font_style in ("italic", "oblique")
    if is_italic:
        em.write('{}.FontFace = makeFontFace({}, {}, Enum.FontStyle.Italic)'.format(
            var, lua_string(fam), lua_string(weight)))
    else:
        em.write('{}.FontFace = makeFontFace({}, {})'.format(
            var, lua_string(fam), lua_string(weight)))

    if TEXT_MODE == "fixed":
        css_font_px = int(round(styles.get("fontSize") or 14))
        em.write('{}.TextSize = {}'.format(var, css_font_px))
        em.write('{}.TextScaled = false'.format(var))
    else:
        em.write('{}.TextScaled = true'.format(var))
        em.write('applyTextSizeConstraint({}, 1, 100)'.format(var))

    align = styles.get("textAlign", "left") or "left"
    if align in ("left", "start", ""):
        display_v = (styles.get("display") or "").lower()
        if display_v == "flex":
            flex_dir = (styles.get("flexDir") or "row").lower()
            justify_v = (styles.get("justify") or "").lower()
            if flex_dir.startswith("row"):
                if justify_v == "center":
                    align = "center"
                elif justify_v in ("flex-end", "end", "right"):
                    align = "right"
    align_map = {"left": "Left", "center": "Center", "right": "Right",
                 "start": "Left", "end": "Right"}
    em.write('{}.TextXAlignment = Enum.TextXAlignment.{}'.format(
        var, align_map.get(align, "Left")))
    em.write('{}.TextYAlignment = Enum.TextYAlignment.Center'.format(var))
    em.write('{}.TextWrapped = true'.format(var))
    em.write('{}.Parent = {}'.format(var, parent_var))

    pad_styles = styles.get("pad") or {}
    pad_t = int(round(pad_styles.get("t") or 0))
    pad_r = int(round(pad_styles.get("r") or 0))
    pad_b = int(round(pad_styles.get("b") or 0))
    pad_l = int(round(pad_styles.get("l") or 0))
    if max(pad_t, pad_r, pad_b, pad_l) > 0 and not node.get("_pillFitContent"):
        pad_var = em.new_var("Pad")
        em.write('{} = Instance.new("UIPadding")'.format(pad_var))
        em.write('{}.PaddingTop = UDim.new(0, {})'.format(pad_var, pad_t))
        em.write('{}.PaddingRight = UDim.new(0, {})'.format(pad_var, pad_r))
        em.write('{}.PaddingBottom = UDim.new(0, {})'.format(pad_var, pad_b))
        em.write('{}.PaddingLeft = UDim.new(0, {})'.format(pad_var, pad_l))
        em.write('{}.Parent = {}'.format(pad_var, var))

    em.blank()
    return var


def emit_node(em, node, parent_var, parent_rect, layout_order, in_layout=False):
    cls = decide_class(node)
    rect = node["rect"]
    styles = node.get("styles") or {}
    has_children = bool(node.get("children"))

    text_shadow = styles.get("textShadow")
    has_text_content = bool((node.get("text") or "").strip()) or bool(node.get("richText"))
    text_outline_thickness = None
    text_outline_color = None
    drop_shadow_stops = []
    shadow_vars_emitted = []
    if (text_shadow and not in_layout
            and cls in ("TextLabel", "TextButton", "TextBox")
            and has_text_content):
        all_stops = text_shadow.get("stops") or [text_shadow]
        text_outline_thickness, text_outline_color, drop_shadow_stops = (
            classify_text_shadow_stops(all_stops))
        for i, stop in enumerate(drop_shadow_stops):
            suffix = "Shadow" if i == 0 else "Shadow{}".format(i + 1)
            sv = emit_text_shadow(em, node, stop, parent_var, parent_rect, layout_order, suffix)
            shadow_vars_emitted.append(sv)

    if (SHADOW_WRAP_OWNERS
            and styles.get("boxShadow")):
        rot_w = styles.get("rotation") or 0
        sc_w = styles.get("scale") or 1.0
        tx_w = styles.get("translateX") or 0
        ty_w = styles.get("translateY") or 0
        has_transform_w = (abs(sc_w - 1.0) > 0.005
                           or abs(rot_w) > 0.01
                           or abs(tx_w) > 0.01 or abs(ty_w) > 0.01)
        wrap_name = (node.get("name") or "node") + "_Box"
        wrapper_var = em.new_var(wrap_name)
        em.write('{} = Instance.new("Frame")'.format(wrapper_var))
        em.write('{}.Name = {}'.format(wrapper_var, lua_string(wrap_name)))
        if in_layout:
            em.write('{}.Position = {}'.format(wrapper_var, lua_udim2_scale(0, 0)))
        elif has_transform_w:
            cx_frac = (rect["x"] + rect["w"]/2 + tx_w - parent_rect["x"]) / parent_rect["w"] if parent_rect["w"] else 0
            cy_frac = (rect["y"] + rect["h"]/2 + ty_w - parent_rect["y"]) / parent_rect["h"] if parent_rect["h"] else 0
            em.write('{}.Position = {}'.format(wrapper_var, lua_udim2_scale(cx_frac, cy_frac)))
        else:
            xs = (rect["x"] - parent_rect["x"]) / parent_rect["w"] if parent_rect["w"] else 0
            ys = (rect["y"] - parent_rect["y"]) / parent_rect["h"] if parent_rect["h"] else 0
            em.write('{}.Position = {}'.format(wrapper_var, lua_udim2_scale(xs, ys)))
        em.write('{}.Size = {}'.format(wrapper_var, lua_udim2_size(
            parent_rect["w"], parent_rect["h"], rect["w"], rect["h"])))
        em.write('{}.AnchorPoint = {}'.format(
            wrapper_var, "Vector2.new(0.5, 0.5)" if (has_transform_w and not in_layout) else "Vector2.zero"))
        em.write('{}.LayoutOrder = {}'.format(wrapper_var, layout_order))
        em.write('{}.BackgroundTransparency = 1'.format(wrapper_var))
        em.write('{}.BorderSizePixel = 0'.format(wrapper_var))
        em.write('{}.Parent = {}'.format(wrapper_var, parent_var))
        if abs(sc_w - 1.0) > 0.005:
            sv_w = em.new_var("Scale")
            em.write('{} = Instance.new("UIScale")'.format(sv_w))
            em.write('{}.Scale = {}'.format(sv_w, lua_num(sc_w)))
            em.write('{}.Parent = {}'.format(sv_w, wrapper_var))
        parent_var = wrapper_var
        parent_rect = dict(rect)
        styles = dict(styles)
        styles["translateX"] = 0
        styles["translateY"] = 0
        styles["scale"] = 1.0
        layout_order = 0

    var = em.new_var(node.get("name") or "node")

    bw_for_shrink = styles.get("borderW") or 0
    bc_for_shrink = styles.get("borderColor")
    if (bw_for_shrink > 0 and bc_for_shrink and STROKE_MODE == "border"
            and bw_for_shrink * 2 < (rect.get("w") or 0)
            and bw_for_shrink * 2 < (rect.get("h") or 0)):
        rect = {
            "x": rect["x"] + bw_for_shrink,
            "y": rect["y"] + bw_for_shrink,
            "w": rect["w"] - 2 * bw_for_shrink,
            "h": rect["h"] - 2 * bw_for_shrink,
        }

    instance_cls = cls
    use_canvasgroup = False
    if CLIP_MODE == "canvasgroup" and cls == "Frame":
        own_cr_cg = styles.get("cornerRadius") or 0
        own_op_cg = styles.get("opacity")
        rounded_clip = (styles.get("overflowHidden") and own_cr_cg > 0)
        grouped_opacity = (own_op_cg is not None and own_op_cg < 0.995
                           and bool(node.get("children")))
        if rounded_clip or grouped_opacity:
            instance_cls = "CanvasGroup"
            use_canvasgroup = True

    em.write('{} = Instance.new({})'.format(var, lua_string(instance_cls)))
    em.write("{}.Name = {}".format(var, lua_string(node.get("name") or "Frame")))

    ws = rect["w"] / parent_rect["w"] if parent_rect["w"] else 0
    hs = rect["h"] / parent_rect["h"] if parent_rect["h"] else 0

    rot = styles.get("rotation") or 0
    scale_factor = styles.get("scale") or 1.0
    tx = styles.get("translateX") or 0
    ty = styles.get("translateY") or 0
    has_transform = (abs(scale_factor - 1.0) > 0.005
                     or abs(rot) > 0.01
                     or abs(tx) > 0.01 or abs(ty) > 0.01)

    if in_layout:
        em.write("{}.Position = {}".format(var, lua_udim2_scale(0, 0)))
    elif has_transform:
        cx_frac = (rect["x"] + rect["w"]/2 + tx - parent_rect["x"]) / parent_rect["w"] if parent_rect["w"] else 0
        cy_frac = (rect["y"] + rect["h"]/2 + ty - parent_rect["y"]) / parent_rect["h"] if parent_rect["h"] else 0
        em.write("{}.Position = {}".format(var, lua_udim2_scale(cx_frac, cy_frac)))
    else:
        xs = (rect["x"] - parent_rect["x"]) / parent_rect["w"] if parent_rect["w"] else 0
        ys = (rect["y"] - parent_rect["y"]) / parent_rect["h"] if parent_rect["h"] else 0
        em.write("{}.Position = {}".format(var, lua_udim2_scale(xs, ys)))
    em.write("{}.Size = {}".format(var, lua_udim2_size(
        parent_rect["w"], parent_rect["h"], rect["w"], rect["h"])))
    em.write("{}.AnchorPoint = {}".format(
        var, "Vector2.new(0.5, 0.5)" if (has_transform and not in_layout) else "Vector2.zero"))

    if abs(rot) > 0.01:
        em.write("{}.Rotation = {}".format(var, lua_num(rot)))

    if abs(scale_factor - 1.0) > 0.005:
        scale_var = em.new_var("Scale")
        em.write('{} = Instance.new("UIScale")'.format(scale_var))
        em.write('{}.Scale = {}'.format(scale_var, lua_num(scale_factor)))
        em.write('{}.Parent = {}'.format(scale_var, var))

    has_r17_child = any(c.get("_recipe17") for c in (node.get("children") or []))
    is_r17_self = bool(node.get("_recipe17"))
    if styles.get("overflowHidden") and not has_r17_child and not is_r17_self:
        if not use_canvasgroup:
            em.write("{}.ClipsDescendants = true".format(var))

    bg = styles.get("bg")
    bgg = styles.get("bgGrad") or {}
    bgg_stops = bgg.get("colors") or []
    has_visible_gradient = len(bgg_stops) >= 2
    needs_cg_bglayer = use_canvasgroup and has_visible_gradient
    is_conic = styles.get("conicMarker") is not None and not has_visible_gradient
    is_bg_clip_text = (styles.get("bgClipText")
                       and cls in ("TextLabel", "TextButton")
                       and (node.get("text") or node.get("richText"))
                       and has_visible_gradient)

    suppress_bg = node.get("_suppressBg") or node.get("_suppressOwnBg")
    if suppress_bg:
        em.write("{}.BackgroundColor3 = Color3.new(1, 1, 1)".format(var))
        em.write("{}.BackgroundTransparency = 1".format(var))
    elif is_conic:
        conic = styles.get("conicMarker") or {}
        conic_colors = conic.get("colors") or []
        if len(conic_colors) >= 2:
            first_c = conic_colors[0]
            last_c = conic_colors[-1]
            em.write("{}.BackgroundColor3 = {}".format(var,
                lua_color3_rgb(first_c.get("r", 255), first_c.get("g", 255), first_c.get("b", 255))))
            em.write("{}.BackgroundTransparency = 0".format(var))
            em.write("applyGradient({}, {{{}, {}}}, 45)".format(var,
                lua_color3_rgb(first_c.get("r", 255), first_c.get("g", 255), first_c.get("b", 255)),
                lua_color3_rgb(last_c.get("r", 255), last_c.get("g", 255), last_c.get("b", 255))))
        else:
            em.write("{}.BackgroundColor3 = Color3.new(1, 1, 1)".format(var))
            em.write("{}.BackgroundTransparency = 1".format(var))
    elif is_bg_clip_text:
        em.write("{}.BackgroundColor3 = Color3.new(1, 1, 1)".format(var))
        em.write("{}.BackgroundTransparency = 1".format(var))
    elif has_visible_gradient:
        if needs_cg_bglayer:
            em.write("{}.BackgroundColor3 = Color3.new(1, 1, 1)".format(var))
            em.write("{}.BackgroundTransparency = 1".format(var))
        else:
            em.write("{}.BackgroundColor3 = Color3.new(1, 1, 1)".format(var))
            em.write("{}.BackgroundTransparency = 0".format(var))
    elif bg and bg.get("a", 0) > 0.01:
        em.write("{}.BackgroundColor3 = {}".format(var, lua_color3_rgb(bg["r"], bg["g"], bg["b"])))
        em.write("{}.BackgroundTransparency = {}".format(var, lua_num(1.0 - bg.get("a", 1.0))))
    else:
        em.write("{}.BackgroundColor3 = Color3.new(1, 1, 1)".format(var))
        em.write("{}.BackgroundTransparency = 1".format(var))
    em.write("{}.BorderSizePixel = 0".format(var))

    opacity_v = styles.get("opacity")
    if opacity_v is not None and opacity_v < 0.995:
        if use_canvasgroup:
            em.write("{}.GroupTransparency = {}".format(var, lua_num(1.0 - opacity_v)))
        else:
            em.write("{0}.BackgroundTransparency = 1 - (1 - {0}.BackgroundTransparency) * {1}".format(
                var, lua_num(opacity_v)))

    if is_conic:
        em.write('{}:SetAttribute("_PhaseBConic", true)'.format(var))

    zi = styles.get("zIndex")
    if zi is not None:
        em.write("{}.ZIndex = {}".format(var, max(1, min(1000, int(zi)))))
    else:
        nm = node.get("name") or ""
        if nm.endswith("Before") or nm.endswith("After"):
            em.write("{}.ZIndex = 12".format(var))
        else:
            em.write("{}.ZIndex = 2".format(var))
    em.write("{}.LayoutOrder = {}".format(var, layout_order))

    icon_rich = None
    if node.get("iconName") and node["iconName"] in BUILDER_ICON_MAP:
        lig, filled = BUILDER_ICON_MAP[node["iconName"]]
        body = '<font family="{}">{}</font>'.format(BUILDER_ICONS_ASSET, lig)
        icon_rich = "<b>" + body + "</b>" if filled else body

    if cls in ("TextLabel", "TextButton", "TextBox"):
        if cls == "TextBox":
            text = node.get("inputValue") or ""
        else:
            text = node.get("text") or ""
        rich = node.get("richText") or icon_rich
        tt = styles.get("textTransform") or "none"
        if text and not node.get("richText") and not icon_rich:
            if tt == "uppercase":
                text = text.upper()
            elif tt == "lowercase":
                text = text.lower()
            elif tt == "capitalize":
                text = text.title()
        deco = styles.get("textDecorationLine") or "none"
        if text and not node.get("richText") and not icon_rich and deco and deco != "none":
            wrapped = text
            if "line-through" in deco:
                wrapped = "<s>{}</s>".format(wrapped)
            if "underline" in deco:
                wrapped = "<u>{}</u>".format(wrapped)
            if wrapped != text:
                rich = wrapped
        em.write("{}.AutoLocalize = true".format(var))
        if has_children and not (text or rich):
            em.write("{}.Text = \"\"".format(var))
        else:
            if rich:
                em.write("{}.Text = {}".format(var, lua_string(rich)))
                em.write("{}.RichText = true".format(var))
            else:
                em.write("{}.Text = {}".format(var, lua_string(text)))

        color = styles.get("color") or {"r": 233, "g": 229, "b": 255}
        if has_visible_gradient and (text or rich):
            em.write("{}.TextColor3 = Color3.new(1, 1, 1)".format(var))
        else:
            em.write("{}.TextColor3 = {}".format(var, lua_color3_rgb(color["r"], color["g"], color["b"])))

        fam = family_for(styles.get("fontFamily"))
        weight = weight_for(styles.get("fontWeight") or "400", family=fam)
        font_style = (styles.get("fontStyle") or "normal").lower()
        is_italic = font_style in ("italic", "oblique")
        if is_italic:
            em.write("{}.FontFace = makeFontFace({}, {}, Enum.FontStyle.Italic)".format(
                var, lua_string(fam), lua_string(weight)))
        else:
            em.write("{}.FontFace = makeFontFace({}, {})".format(
                var, lua_string(fam), lua_string(weight)))

        align = styles.get("textAlign", "left") or "left"
        if align in ("left", "start", ""):
            display_v = (styles.get("display") or "").lower()
            if display_v == "flex":
                flex_dir = (styles.get("flexDir") or "row").lower()
                justify_v = (styles.get("justify") or "").lower()
                if flex_dir.startswith("row"):
                    if justify_v == "center":
                        align = "center"
                    elif justify_v in ("flex-end", "end", "right"):
                        align = "right"
        align_map_lua = {"left": "Left", "center": "Center", "right": "Right",
                         "start": "Left", "end": "Right"}
        em.write("{}.TextXAlignment = Enum.TextXAlignment.{}".format(
            var, align_map_lua.get(align, "Left")))
        em.write("{}.TextYAlignment = Enum.TextYAlignment.Center".format(var))

        ws = (styles.get("whiteSpace") or "normal").lower()
        to = (styles.get("textOverflow") or "clip").lower()
        if ws == "nowrap":
            em.write("{}.TextWrapped = false".format(var))
            if to == "ellipsis":
                em.write("{}.TextTruncate = Enum.TextTruncate.AtEnd".format(var))
        else:
            em.write("{}.TextWrapped = true".format(var))

        lh = styles.get("lineHeight")
        if lh and lh > 0:
            em.write("{}.LineHeight = {}".format(var, lua_num(max(1.0, min(3.0, lh)))))

        if cls == "TextButton":
            em.write("{}.AutoButtonColor = false".format(var))

        own_bg_opaque = bg and bg.get("a", 0) > 0.5
        if TEXT_MODE != "fixed" and not has_visible_gradient and not own_bg_opaque:
            em.write("{}.TextStrokeColor3 = Color3.fromRGB(10, 8, 22)".format(var))
            em.write("{}.TextStrokeTransparency = 0.55".format(var))

        if TEXT_MODE == "fixed":
            css_font_px = int(round(styles.get("fontSize") or 14))
            em.write("{}.TextSize = {}".format(var, css_font_px))
            em.write("{}.TextScaled = false".format(var))
        else:
            em.write("{}.TextScaled = true".format(var))
            em.write("applyTextSizeConstraint({}, 1, 100)".format(var))

        if cls == "TextBox":
            ph = node.get("placeholder") or ""
            if ph:
                em.write("{}.PlaceholderText = {}".format(var, lua_string(ph)))
                em.write("{}.PlaceholderColor3 = Color3.fromRGB(170, 170, 170)".format(var))
            em.write("{}.AutoLocalize = false".format(var))
            itype = (node.get("inputType") or "text").lower()
            if itype == "password":
                pass
            elif itype == "number":
                pass

        if node.get("_pillFitContent"):
            rh = int(rect["h"] or 0)
            text_for_len = (node.get("text") or "")
            is_short_badge = 0 < len(text_for_len.strip()) <= 3
            if is_short_badge:
                em.write("{}.TextXAlignment = Enum.TextXAlignment.Center".format(var))
            else:
                em.write("{}.AutomaticSize = Enum.AutomaticSize.X".format(var))
                em.write("{}.Size = UDim2.new(0, 0, {}.Size.Y.Scale, {}.Size.Y.Offset)".format(var, var, var))
            pad_styles_pill = styles.get("pad") or {}
            css_t = int(round(pad_styles_pill.get("t") or 0))
            css_r = int(round(pad_styles_pill.get("r") or 0))
            css_b = int(round(pad_styles_pill.get("b") or 0))
            css_l = int(round(pad_styles_pill.get("l") or 0))
            if max(css_t, css_r, css_b, css_l) > 0:
                side_pad_l = css_l
                side_pad_r = css_r
                vert_pad_t = css_t
                vert_pad_b = css_b
            else:
                side_pad_l = max(6, int(round(rh * 0.5)))
                side_pad_r = side_pad_l
                vert_pad_t = max(2, int(round(rh * 0.2)))
                vert_pad_b = vert_pad_t
            side_pad = side_pad_l
            vert_pad = vert_pad_t
            pp = em.new_var("PillPad")
            em.write('{} = Instance.new("UIPadding")'.format(pp))
            em.write('{}.PaddingLeft = UDim.new(0, {})'.format(pp, side_pad_l))
            em.write('{}.PaddingRight = UDim.new(0, {})'.format(pp, side_pad_r))
            em.write('{}.PaddingTop = UDim.new(0, {})'.format(pp, vert_pad_t))
            em.write('{}.PaddingBottom = UDim.new(0, {})'.format(pp, vert_pad_b))
            em.write('{}.Parent = {}'.format(pp, var))

        _pad = styles.get("pad") or {}
        _has_html_pad = any((_pad.get(k) or 0) > 0.5 for k in ("t", "r", "b", "l"))
        if (not node.get("_pillFitContent") and not _has_html_pad
                and (node.get("text") or node.get("richText"))):
            icon_right = 0
            for c in (node.get("children") or []):
                cr = c.get("rect") or {}
                is_icon = c.get("tag") == "svg" or c.get("isIconPlaceholder")
                if not is_icon:
                    continue
                rel_x = cr.get("x", 0) - rect["x"]
                if rel_x < rect["w"] * 0.3 and cr.get("w", 0) < rect["w"] * 0.35:
                    icon_right = max(icon_right, int(round(rel_x + cr.get("w", 0))))
            if icon_right > 0:
                icon_pad = icon_right + 8
                ip = em.new_var("IconPad")
                em.write('{} = Instance.new("UIPadding")'.format(ip))
                em.write('{}.PaddingLeft = UDim.new(0, {})'.format(ip, icon_pad))
                em.write('{}.Parent = {}'.format(ip, var))

    if cls == "ImageLabel":
        img_src = node.get("imgSrc")
        asset_id = None
        if img_src:
            asset_id = (ASSET_MANIFEST.get("images") or {}).get(img_src)
        if asset_id:
            em.write('{}.Image = {}'.format(var, lua_string(asset_id)))
        else:
            em.write('{}.Image = ""'.format(var))
            if img_src:
                em.write('-- TODO: upload {} to Roblox and add to asset manifest'.format(img_src))
        color = styles.get("color") or {"r": 255, "g": 255, "b": 255}
        em.write("{}.ImageColor3 = {}".format(var, lua_color3_rgb(color["r"], color["g"], color["b"])))
        em.write("{}.ImageTransparency = 0".format(var))
        em.write("{}.ScaleType = Enum.ScaleType.Fit".format(var))
        em.write("{}.Active = false".format(var))

    if cls == "ScrollingFrame":
        scroll = styles.get("overflowScroll") or {}
        if scroll.get("x") and scroll.get("y"):
            direction, auto_size = "XY", "XY"
        elif scroll.get("x"):
            direction, auto_size = "X", "X"
        else:
            direction, auto_size = "Y", "Y"
        em.write('{}.ScrollingDirection = Enum.ScrollingDirection.{}'.format(var, direction))
        em.write('{}.AutomaticCanvasSize = Enum.AutomaticSize.{}'.format(var, auto_size))
        em.write('{}.CanvasSize = UDim2.new()'.format(var))
        em.write('{}.ScrollBarThickness = 6'.format(var))
        em.write('{}.ScrollBarImageColor3 = Color3.fromRGB(170, 170, 200)'.format(var))
        em.write('{}.BorderSizePixel = 0'.format(var))

    if opacity_v is not None and opacity_v < 0.995 and not use_canvasgroup:
        if cls in ("TextLabel", "TextButton", "TextBox"):
            em.write("{0}.TextTransparency = 1 - (1 - {0}.TextTransparency) * {1}".format(
                var, lua_num(opacity_v)))
        if cls == "ImageLabel":
            em.write("{0}.ImageTransparency = 1 - (1 - {0}.ImageTransparency) * {1}".format(
                var, lua_num(opacity_v)))

    em.write("{}.Parent = {}".format(var, parent_var))

    pad_styles = styles.get("pad") or {}
    pad_t = int(round(pad_styles.get("t") or 0))
    pad_r = int(round(pad_styles.get("r") or 0))
    pad_b = int(round(pad_styles.get("b") or 0))
    pad_l = int(round(pad_styles.get("l") or 0))
    has_list_layout = bool(node.get("_layout"))
    is_text_bearing = (cls in ("TextLabel", "TextButton", "TextBox")
                       and (bool((node.get("text") or "").strip())
                            or bool(node.get("richText"))))
    if (max(pad_t, pad_r, pad_b, pad_l) > 0
            and not node.get("_pillFitContent")
            and (has_list_layout or is_text_bearing)):
        pad_var = em.new_var("Pad")
        em.write('{} = Instance.new("UIPadding")'.format(pad_var))
        em.write('{}.PaddingTop = UDim.new(0, {})'.format(pad_var, pad_t))
        em.write('{}.PaddingRight = UDim.new(0, {})'.format(pad_var, pad_r))
        em.write('{}.PaddingBottom = UDim.new(0, {})'.format(pad_var, pad_b))
        em.write('{}.PaddingLeft = UDim.new(0, {})'.format(pad_var, pad_l))
        em.write('{}.Parent = {}'.format(pad_var, var))

    cr = styles.get("cornerRadius") or 0
    cr_scale = styles.get("cornerRadiusScale")
    inherited_cr = node.get("_inheritedCornerRadius") or 0
    if inherited_cr > 0 and (cr == 0 or cr >= (inherited_cr + 6)):
        cr = inherited_cr
        cr_scale = None
    if node.get("_suppressBg"):
        cr = 0
        cr_scale = None
    if cr_scale and cr_scale > 0:
        em.write("applyCorner({}, UDim.new({}, 0))".format(var, lua_num(cr_scale)))
    elif cr > 0:
        em.write("applyCorner({}, {})".format(var, int(round(cr))))

    cradii = styles.get("cornerRadii")
    if cradii and cr > 0:
        own_bg = styles.get("bg") or {}
        own_bw = styles.get("borderW") or 0
        own_bc = styles.get("borderColor")
        if (own_bg.get("a") or 0) > 0.5:
            outer_sides = {
                "tl": ("top", "left"),
                "tr": ("top", "right"),
                "br": ("bottom", "right"),
                "bl": ("bottom", "left"),
            }
            cover_w_ratio = (cr / rect["w"]) if rect["w"] else 0
            cover_h_ratio = (cr / rect["h"]) if rect["h"] else 0
            cover_too_large = max(cover_w_ratio, cover_h_ratio) > 0.4
            for corner_key, this_r in cradii.items():
                this_r_i = int(round(this_r or 0))
                if this_r_i >= int(round(cr)):
                    continue
                if cover_too_large:
                    continue
                cv = em.new_var("Cover" + corner_key.upper())
                em.write('{} = Instance.new("Frame")'.format(cv))
                em.write('{}.Name = "Cover{}"'.format(cv, corner_key.upper()))
                em.write('{}.Size = UDim2.new(0, {}, 0, {})'.format(cv, int(round(cr)), int(round(cr))))
                anchor_pos = {
                    "tl": ("Vector2.new(0, 0)", "UDim2.fromScale(0, 0)"),
                    "tr": ("Vector2.new(1, 0)", "UDim2.fromScale(1, 0)"),
                    "br": ("Vector2.new(1, 1)", "UDim2.fromScale(1, 1)"),
                    "bl": ("Vector2.new(0, 1)", "UDim2.fromScale(0, 1)"),
                }[corner_key]
                em.write('{}.AnchorPoint = {}'.format(cv, anchor_pos[0]))
                em.write('{}.Position = {}'.format(cv, anchor_pos[1]))
                em.write('{}.BackgroundColor3 = {}'.format(cv,
                    lua_color3_rgb(int(own_bg.get("r", 0)),
                                   int(own_bg.get("g", 0)),
                                   int(own_bg.get("b", 0)))))
                em.write('{}.BackgroundTransparency = {}'.format(cv,
                    lua_num(1.0 - own_bg.get("a", 1.0))))
                em.write('{}.BorderSizePixel = 0'.format(cv))
                em.write('{}.ZIndex = 11'.format(cv))
                em.write('{}.Parent = {}'.format(cv, var))
                if this_r_i > 0:
                    em.write('applyCorner({}, {})'.format(cv, this_r_i))
                if own_bw > 0 and own_bc:
                    sw_int = max(1, int(round(own_bw)))
                    bc = own_bc
                    border_lit = lua_color3_rgb(int(bc.get("r", 0)), int(bc.get("g", 0)), int(bc.get("b", 0)))
                    border_trans = lua_num(1.0 - bc.get("a", 1.0))
                    for side in outer_sides[corner_key]:
                        ev = em.new_var("CoverEdge" + side.capitalize())
                        em.write('{} = Instance.new("Frame")'.format(ev))
                        em.write('{}.Name = "CoverEdge{}"'.format(ev, side.capitalize()))
                        em.write('{}.BackgroundColor3 = {}'.format(ev, border_lit))
                        em.write('{}.BackgroundTransparency = {}'.format(ev, border_trans))
                        em.write('{}.BorderSizePixel = 0'.format(ev))
                        em.write('{}.ZIndex = 12'.format(ev))
                        if side == "top":
                            em.write('{}.Size = UDim2.new(1, 0, 0, {})'.format(ev, sw_int))
                            em.write('{}.AnchorPoint = Vector2.new(0, 0)'.format(ev))
                            em.write('{}.Position = UDim2.fromScale(0, 0)'.format(ev))
                        elif side == "bottom":
                            em.write('{}.Size = UDim2.new(1, 0, 0, {})'.format(ev, sw_int))
                            em.write('{}.AnchorPoint = Vector2.new(0, 1)'.format(ev))
                            em.write('{}.Position = UDim2.fromScale(0, 1)'.format(ev))
                        elif side == "left":
                            em.write('{}.Size = UDim2.new(0, {}, 1, 0)'.format(ev, sw_int))
                            em.write('{}.AnchorPoint = Vector2.new(0, 0)'.format(ev))
                            em.write('{}.Position = UDim2.fromScale(0, 0)'.format(ev))
                        elif side == "right":
                            em.write('{}.Size = UDim2.new(0, {}, 1, 0)'.format(ev, sw_int))
                            em.write('{}.AnchorPoint = Vector2.new(1, 0)'.format(ev))
                            em.write('{}.Position = UDim2.fromScale(1, 0)'.format(ev))
                        em.write('{}.Parent = {}'.format(ev, cv))

    bw = styles.get("borderW") or 0
    bc = styles.get("borderColor")
    if bw > 0 and bc:
        stroke_color = lua_color3_rgb(bc["r"], bc["g"], bc["b"])
        trans = bc.get("a", 1.0)
        r_norm, g_norm, b_norm = bc["r"]/255.0, bc["g"]/255.0, bc["b"]/255.0
        lumin = 0.299*r_norm + 0.587*g_norm + 0.114*b_norm
        is_accent = lumin > 0.55 and max(r_norm, g_norm, b_norm) > 0.7
        accent_mult = 1.6 if (is_accent and STROKE_MODE != "border") else 1.0
        effective_bw = max(1.0, bw * accent_mult)
        own_bg_val = styles.get("bg") or {}
        own_cr_val = styles.get("cornerRadius") or 0
        has_text = bool(node.get("text") or node.get("richText"))
        is_invisible_pill = (own_bg_val.get("a", 0) < 0.2 and own_cr_val >= 4 and has_text)
        is_r17_card = bool(node.get("_recipe17"))
        rect_h_v = (rect.get("h") or 0)
        is_thin_pill = (own_cr_val >= 8
                        and own_cr_val >= rect_h_v * 0.4
                        and effective_bw <= 2.0)
        if is_invisible_pill or is_r17_card or is_thin_pill:
            mode = "Enum.ApplyStrokeMode.Border"
        elif STROKE_MODE == "border":
            mode = "Enum.ApplyStrokeMode.Border"
        else:
            mode = "Enum.ApplyStrokeMode.Contextual"
        stroke_fn = "applyStackedStroke" if is_invisible_pill else "applyStroke"
        if trans < 1.0 and stroke_fn == "applyStroke":
            em.write("applyStroke({}, {}, {}, {}, {})".format(
                var, stroke_color, lua_num(effective_bw), mode, lua_num(1.0 - trans)))
        else:
            em.write("{}({}, {}, {}, {})".format(
                stroke_fn, var, stroke_color, lua_num(effective_bw), mode))
    elif (cls in ("TextLabel", "TextButton")
          and has_visible_gradient
          and (node.get("text") or node.get("richText"))
          and not is_bg_clip_text):
        font_size = styles.get("fontSize") or 14
        rh_eff = min(rect["h"], font_size * 2.5)
        stroke_thick = max(4, round(rh_eff * 0.3))
        em.write("applyStroke({}, Color3.fromRGB(10, 8, 22), {}, Enum.ApplyStrokeMode.Contextual, 0)"
                 .format(var, stroke_thick))

    if (text_outline_thickness and text_outline_color
            and cls in ("TextLabel", "TextButton")
            and (node.get("text") or node.get("richText"))):
        oc = text_outline_color
        outline_trans = 1.0 - oc.get("a", 1.0)
        em.write(
            "applyStroke({}, {}, {}, Enum.ApplyStrokeMode.Contextual, {})".format(
                var,
                lua_color3_rgb(oc.get("r", 0), oc.get("g", 0), oc.get("b", 0)),
                int(text_outline_thickness),
                lua_num(outline_trans)))
        em.write("{}.TextWrapped = false".format(var))
        for sv in shadow_vars_emitted:
            em.write("{}.TextWrapped = false".format(sv))

    if has_visible_gradient and not node.get("_suppressGradient"):
        deg = bgg.get("deg", 180)
        rot = (deg - 90) % 360
        gradient_target = var
        if needs_cg_bglayer:
            bg_layer = em.new_var("BgLayer")
            em.write('{} = Instance.new("Frame")'.format(bg_layer))
            em.write('{}.Name = "BgLayer"'.format(bg_layer))
            em.write('{}.Size = UDim2.fromScale(1, 1)'.format(bg_layer))
            em.write('{}.Position = UDim2.fromScale(0, 0)'.format(bg_layer))
            em.write('{}.AnchorPoint = Vector2.zero'.format(bg_layer))
            em.write('{}.BackgroundColor3 = Color3.new(1, 1, 1)'.format(bg_layer))
            em.write('{}.BackgroundTransparency = 0'.format(bg_layer))
            em.write('{}.BorderSizePixel = 0'.format(bg_layer))
            em.write('{}.ZIndex = 0'.format(bg_layer))
            em.write('{}.Parent = {}'.format(bg_layer, var))
            gradient_target = bg_layer

        emit_stops = bgg_stops
        emit_pos_raw = [c.get("pos") for c in bgg_stops]
        if GRADIENT_OKLAB_MIDPOINTS > 0:
            emit_stops, emit_pos_norm = inject_oklab_midpoints(
                bgg_stops, emit_pos_raw, GRADIENT_OKLAB_MIDPOINTS)
            emit_pos_raw = emit_pos_norm

        stops_lua = ", ".join(lua_color3_rgb(c["r"], c["g"], c["b"]) for c in emit_stops)
        positions = []
        any_pos = False
        for p in emit_pos_raw:
            if p is not None:
                any_pos = True
                positions.append(lua_num(float(p)))
            else:
                positions.append("nil")
        alphas = []
        any_alpha = False
        for c in emit_stops:
            a = c.get("a", 1.0)
            if a < 0.999:
                any_alpha = True
            alphas.append(lua_num(float(a)))
        alpha_arg = ""
        if any_alpha:
            alpha_arg = ", {" + ", ".join(alphas) + "}"
            if not any_pos:
                em.write("applyGradient({}, {{{}}}, {}, nil{})".format(
                    gradient_target, stops_lua, lua_num(rot), alpha_arg))
            else:
                pos_lua = ", ".join(positions)
                em.write("applyGradient({}, {{{}}}, {}, {{{}}}{})".format(
                    gradient_target, stops_lua, lua_num(rot), pos_lua, alpha_arg))
        elif any_pos:
            pos_lua = ", ".join(positions)
            em.write("applyGradient({}, {{{}}}, {}, {{{}}})".format(
                gradient_target, stops_lua, lua_num(rot), pos_lua))
        else:
            em.write("applyGradient({}, {{{}}}, {})".format(gradient_target, stops_lua, lua_num(rot)))

    r17 = node.get("_recipe17")
    if r17:
        r17_var = em.new_var("R17BG")
        em.write('{} = Instance.new("Frame")'.format(r17_var))
        em.write('{}.Name = "_R17_BG"'.format(r17_var))
        em.write('{}.Size = UDim2.fromScale(1, 1)'.format(r17_var))
        em.write('{}.Position = UDim2.fromScale(0, 0)'.format(r17_var))
        em.write('{}.AnchorPoint = Vector2.zero'.format(r17_var))
        em.write('{}.BackgroundColor3 = Color3.new(1, 1, 1)'.format(r17_var))
        em.write('{}.BackgroundTransparency = 0'.format(r17_var))
        em.write('{}.BorderSizePixel = 0'.format(r17_var))
        em.write('{}.ZIndex = 1'.format(r17_var))
        em.write('{}.Parent = {}'.format(r17_var, var))
        em.write('applyCorner({}, {})'.format(r17_var, int(round(r17["cornerRadius"]))))
        art_top = r17["artTop"]
        art_bot = r17["artBot"]
        bot_c = r17["botColor"]
        split = r17["split"]
        em.write(
            "local {g} = Instance.new(\"UIGradient\")\n"
            "{g}.Rotation = {rot}\n"
            "{g}.Color = ColorSequence.new({{\n"
            "    ColorSequenceKeypoint.new(0.0, {c0}),\n"
            "    ColorSequenceKeypoint.new({s1}, {c1}),\n"
            "    ColorSequenceKeypoint.new({s2}, {c2}),\n"
            "    ColorSequenceKeypoint.new(1.0, {c3}),\n"
            "}})\n"
            "{g}.Parent = {p}".format(
                g=em.new_var("R17Grad"),
                rot=int(r17.get("rotation", 90)),
                c0=lua_color3_rgb(art_top["r"], art_top["g"], art_top["b"]),
                s1=lua_num(max(0.01, split - 0.001)),
                c1=lua_color3_rgb(art_bot["r"], art_bot["g"], art_bot["b"]),
                s2=lua_num(min(0.99, split + 0.001)),
                c2=lua_color3_rgb(bot_c["r"], bot_c["g"], bot_c["b"]),
                c3=lua_color3_rgb(bot_c["r"], bot_c["g"], bot_c["b"]),
                p=r17_var,
            )
        )

    layout = node.get("_layout")
    grid = node.get("_gridLayout")
    shadow = styles.get("boxShadow")

    has_border_bottom = bool(styles.get("borderBottom"))
    needs_wrapper = (bool(layout) or bool(grid)) and (bool(shadow) or has_border_bottom)
    content_parent = var
    if needs_wrapper:
        wrap_var = em.new_var("LayoutWrapper")
        em.write('{} = Instance.new("Frame")'.format(wrap_var))
        em.write('{}.Name = "LayoutWrapper"'.format(wrap_var))
        em.write("{}.Size = UDim2.fromScale(1, 1)".format(wrap_var))
        em.write("{}.Position = UDim2.fromScale(0, 0)".format(wrap_var))
        em.write("{}.AnchorPoint = Vector2.zero".format(wrap_var))
        em.write("{}.BackgroundTransparency = 1".format(wrap_var))
        em.write("{}.BorderSizePixel = 0".format(wrap_var))
        em.write("{}.ZIndex = 1".format(wrap_var))
        em.write("{}.Parent = {}".format(wrap_var, var))
        if layout:
            em.write("applyListLayout({}, {}, {}, {}{})".format(
                wrap_var, lua_string(layout["dir"]), int(layout["padding"]),
                lua_string(layout.get("crossAlign", "stretch")), _layout_extras(layout)))
        else:
            em.write("applyGridLayout({}, {}, {}, {}, {}, {})".format(
                wrap_var,
                lua_num(grid["cellWScale"]), lua_num(grid["cellHScale"]),
                int(grid["padX"]), int(grid["padY"]),
                int(grid.get("maxCols", 0))))
        content_parent = wrap_var
    elif layout:
        em.write("applyListLayout({}, {}, {}, {}{})".format(
            var, lua_string(layout["dir"]), int(layout["padding"]),
            lua_string(layout.get("crossAlign", "stretch")), _layout_extras(layout)))
    elif grid:
        em.write("applyGridLayout({}, {}, {}, {}, {}, {})".format(
            var,
            lua_num(grid["cellWScale"]), lua_num(grid["cellHScale"]),
            int(grid["padX"]), int(grid["padY"]),
            int(grid.get("maxCols", 0))))

    if shadow:
        elem_shadow_mode = SHADOW_MODE
        if "layers" in shadow:
            shadow_layers = shadow["layers"]
        else:
            shadow_layers = [shadow]
        owner_cr_for_shadow = styles.get("cornerRadius") or 0
        owner_cr_scale_for_shadow = styles.get("cornerRadiusScale")
        for layer in shadow_layers:
            shadow_lit = lua_shadow_literal(
                layer, owner_cr_for_shadow,
                rect.get("w") or 0, rect.get("h") or 0,
                mode=elem_shadow_mode,
                owner_cr_scale=owner_cr_scale_for_shadow)
            em.write("applyShadow({}, {})".format(var, shadow_lit))

        for inset in shadow.get("insetLayers") or []:
            ic = inset.get("color") or {"r": 0, "g": 0, "b": 0, "a": 0.5}
            blur = inset.get("blur") or 0
            iw = rect.get("w") or 1
            ih = rect.get("h") or 1
            inset_color = ic
            css_alpha = inset_color.get("a", 1.0)
            per_frame_alpha = 1.0 - math.sqrt(max(0.0, 1.0 - css_alpha))
            it = max(0.0, min(1.0, 1.0 - per_frame_alpha))
            corner_radius = int(round(styles.get("cornerRadius") or 0))
            fade_extend = 1.75
            for axis in ("vertical", "horizontal"):
                axis_len = ih if axis == "vertical" else iw
                fade = max(2, min(blur * fade_extend, axis_len / 2 - 1))
                fade_frac = fade / axis_len if axis_len > 0 else 0.5
                if fade_frac >= 0.5: fade_frac = 0.49
                rot = 90 if axis == "vertical" else 0
                ig_var = em.new_var("InsetGradient" + axis.capitalize())
                em.write('{} = Instance.new("Frame")'.format(ig_var))
                em.write('{}.Name = "InsetGradient{}"'.format(ig_var, axis.capitalize()))
                em.write('{}.Size = UDim2.fromScale(1, 1)'.format(ig_var))
                em.write('{}.Position = UDim2.fromScale(0, 0)'.format(ig_var))
                em.write('{}.AnchorPoint = Vector2.zero'.format(ig_var))
                em.write('{}.BackgroundColor3 = {}'.format(ig_var,
                    lua_color3_rgb(int(inset_color.get("r", 0)),
                                   int(inset_color.get("g", 0)),
                                   int(inset_color.get("b", 0)))))
                em.write('{}.BackgroundTransparency = 0'.format(ig_var))
                em.write('{}.BorderSizePixel = 0'.format(ig_var))
                em.write('{}.ZIndex = 9'.format(ig_var))
                em.write('{}.Parent = {}'.format(ig_var, var))
                if corner_radius > 0:
                    em.write('applyCorner({}, {})'.format(ig_var, corner_radius))
                grad_var = em.new_var("InsetGrad")
                em.write('{} = Instance.new("UIGradient")'.format(grad_var))
                em.write('{}.Color = ColorSequence.new(Color3.fromRGB({}, {}, {}))'.format(
                    grad_var,
                    int(inset_color.get("r", 0)),
                    int(inset_color.get("g", 0)),
                    int(inset_color.get("b", 0))))
                em.write('{}.Transparency = NumberSequence.new({{'.format(grad_var))
                em.write('    NumberSequenceKeypoint.new(0, {}),'.format(lua_num(it)))
                em.write('    NumberSequenceKeypoint.new({}, 1),'.format(lua_num(fade_frac)))
                em.write('    NumberSequenceKeypoint.new({}, 1),'.format(lua_num(1.0 - fade_frac)))
                em.write('    NumberSequenceKeypoint.new(1, {}),'.format(lua_num(it)))
                em.write('})')
                em.write('{}.Rotation = {}'.format(grad_var, rot))
                em.write('{}.Parent = {}'.format(grad_var, ig_var))

    sides = styles.get("borders")
    if sides:
        for side, sd in sides.items():
            if not sd: continue
            sc = sd.get("color") or {"r": 184, "g": 188, "b": 216, "a": 1.0}
            sw = max(1, int(sd.get("w") or 0))
            sv = em.new_var("Border" + side.capitalize())
            em.write('{} = Instance.new("Frame")'.format(sv))
            em.write('{}.Name = "Border{}"'.format(sv, side.capitalize()))
            em.write('{}.BackgroundColor3 = {}'.format(sv,
                lua_color3_rgb(sc.get("r", 184), sc.get("g", 188), sc.get("b", 216))))
            em.write('{}.BackgroundTransparency = {}'.format(sv, lua_num(1.0 - sc.get("a", 1.0))))
            em.write('{}.BorderSizePixel = 0'.format(sv))
            em.write('{}.ZIndex = 10'.format(sv))
            if side == "top":
                em.write('{}.Size = UDim2.new(1, 0, 0, {})'.format(sv, sw))
                em.write('{}.AnchorPoint = Vector2.new(0, 0)'.format(sv))
                em.write('{}.Position = UDim2.fromScale(0, 0)'.format(sv))
            elif side == "bottom":
                em.write('{}.Size = UDim2.new(1, 0, 0, {})'.format(sv, sw))
                em.write('{}.AnchorPoint = Vector2.new(0, 1)'.format(sv))
                em.write('{}.Position = UDim2.fromScale(0, 1)'.format(sv))
            elif side == "left":
                em.write('{}.Size = UDim2.new(0, {}, 1, 0)'.format(sv, sw))
                em.write('{}.AnchorPoint = Vector2.new(0, 0)'.format(sv))
                em.write('{}.Position = UDim2.fromScale(0, 0)'.format(sv))
            elif side == "right":
                em.write('{}.Size = UDim2.new(0, {}, 1, 0)'.format(sv, sw))
                em.write('{}.AnchorPoint = Vector2.new(1, 0)'.format(sv))
                em.write('{}.Position = UDim2.fromScale(1, 0)'.format(sv))
            em.write('{}.Parent = {}'.format(sv, var))

    bb = styles.get("borderBottom")
    if bb:
        bc = bb.get("color") or {"r": 184, "g": 188, "b": 216, "a": 0.3}
        div_var = em.new_var("Divider")
        em.write('{} = Instance.new("Frame")'.format(div_var))
        em.write('{}.Name = "Divider"'.format(div_var))
        em.write('{}.Size = UDim2.new(1, 0, 0, {})'.format(div_var, max(1, int(bb["w"]))))
        em.write('{}.AnchorPoint = Vector2.new(0, 1)'.format(div_var))
        em.write('{}.Position = UDim2.fromScale(0, 1)'.format(div_var))
        em.write('{}.BackgroundColor3 = {}'.format(div_var,
            lua_color3_rgb(bc.get("r", 184), bc.get("g", 188), bc.get("b", 216))))
        em.write('{}.BackgroundTransparency = {}'.format(div_var, lua_num(1.0 - bc.get("a", 1.0))))
        em.write('{}.BorderSizePixel = 0'.format(div_var))
        em.write('{}.ZIndex = 10'.format(div_var))
        em.write('{}.Parent = {}'.format(div_var, var))

    em.blank()

    child_in_layout = bool(layout)
    for i, child in enumerate(node.get("children") or []):
        emit_node(em, child, content_parent, rect, i, in_layout=child_in_layout)


def lua_rect_literal(rect):
    return "{{x={}, y={}, w={}, h={}}}".format(
        lua_num(rect["x"]), lua_num(rect["y"]),
        lua_num(rect["w"]), lua_num(rect["h"]))

def lua_shadow_literal(shadow, owner_cr, owner_w, owner_h, mode="hard", owner_cr_scale=None):
    c = shadow.get("color") or {"r": 0, "g": 0, "b": 0, "a": 0.25}
    extra = ""
    if owner_cr_scale and owner_cr_scale > 0:
        extra = ", ownerCornerRadiusScale={}".format(lua_num(owner_cr_scale))
    return ("{{mode={}, layers=8, offX={}, offY={}, blur={}, spread={}, "
            "color={{r={}, g={}, b={}, a={}}}, "
            "ownerCornerRadius={}, ownerW={}, ownerH={}{}}}"
            .format(
                lua_string(mode),
                lua_num(shadow.get("offX", 0)),
                lua_num(shadow.get("offY", 0)),
                lua_num(shadow.get("blur", 0)),
                lua_num(shadow.get("spread", 0)),
                int(c["r"]), int(c["g"]), int(c["b"]), lua_num(c.get("a", 1.0)),
                int(owner_cr or 0),
                lua_num(max(1, owner_w or 1)), lua_num(max(1, owner_h or 1)),
                extra))


def build_source(tree):
    em = LuaEmitter()
    emit_header(em, SCREENGUI_NAME)
    emit_helpers(em)
    emit_idempotent_cleanup(em, SCREENGUI_NAME)
    emit_screen_gui(em, SCREENGUI_NAME)
    emit_root(em, VIEWPORT_W, VIEWPORT_H, TRANSPARENT_ROOT,
              source_bg=(tree.get("styles") or {}).get("bg"),
              source_grad=(tree.get("styles") or {}).get("bgGrad"),
              source_corner=(tree.get("styles") or {}).get("cornerRadius"),
              source_border_w=(tree.get("styles") or {}).get("borderW"),
              source_border_color=(tree.get("styles") or {}).get("borderColor"))

    source_root_rect = tree["rect"]

    walk_from = tree
    while (len(walk_from.get("children") or []) == 1
           and walk_from["children"][0]["rect"]["w"] == walk_from["rect"]["w"]
           and walk_from["children"][0]["rect"]["h"] == walk_from["rect"]["h"]
           and walk_from["children"][0]["rect"]["x"] == walk_from["rect"]["x"]
           and walk_from["children"][0]["rect"]["y"] == walk_from["rect"]["y"]
           and not walk_from["children"][0].get("text")
           and not walk_from["children"][0].get("richText")
           and not walk_from["children"][0].get("isIconPlaceholder")):
        walk_from = walk_from["children"][0]

    for i, child in enumerate(walk_from.get("children") or []):
        emit_node(em, child, "root", source_root_rect, i, in_layout=False)

    return em.get_source()


def main():
    global TREE_PATH, OUT_PATH, VIEWPORT_W, VIEWPORT_H, SCREENGUI_NAME
    global TRANSPARENT_ROOT, STRIP_BG_FRAMES, INFER_LAYOUTS, INFLATE_TEXT_ROWS, ROOT_FIT, DISPLAY_ORDER
    global TEXT_MODE, STROKE_MODE, ASSET_MANIFEST, CLIP_MODE, SHADOW_MODE
    global GRADIENT_OKLAB_MIDPOINTS, SHADOW_WRAP_OWNERS
    ap = argparse.ArgumentParser()
    ap.add_argument("--tree", required=True)
    ap.add_argument("--out", required=True,
                    help="Output path for the .client.lua builder script")
    ap.add_argument("--root-size", default="1440x900",
                    help="Authored artboard size, e.g. 960x540")
    ap.add_argument("--name", default="ConvertedPanel")
    ap.add_argument("--transparent-root", action="store_true")
    ap.add_argument("--display-order", type=int, default=20,
                    help="ScreenGui.DisplayOrder. Default 20. Use lower (e.g. 5) for a persistent Home backdrop, higher for modals.")
    ap.add_argument("--strip-bg-frames", action="store_true")
    ap.add_argument("--infer-layouts", action="store_true")
    ap.add_argument("--inflate-text-rows", action="store_true")
    ap.add_argument("--root-fit", choices=["pin", "fill", "fill-with-aspect"],
                    default="pin")
    ap.add_argument("--text-mode", choices=["scaled", "fixed"], default="scaled",
                    help="scaled: TextScaled=true; fixed: emit "
                         "TextSize=CSS px and TextScaled=false (validation/master-frame)")
    ap.add_argument("--stroke-mode", choices=["contextual", "border"], default="contextual",
                    help="contextual: stroke straddles edge; border: "
                         "stroke fully outside (matches CSS border, for validation)")
    ap.add_argument("--asset-manifest", default=None,
                    help="JSON file mapping HTML img src → Roblox asset id. "
                         "Schema: {\"images\": {\"<src>\": \"rbxassetid://NNN\"}}")
    ap.add_argument("--clip-mode", choices=["frame", "canvasgroup"], default="frame",
                    help="frame: Frame + ClipsDescendants for rounded clip + per-"
                         "element transparency for opacity (default; rounded "
                         "clip is rectangular-bounds-only and opacity doesn't "
                         "propagate to descendants — both engine gaps). "
                         "canvasgroup: emit CanvasGroup wrapper when overflow:hidden "
                         "+ border-radius OR opacity:N + children — CanvasGroup's "
                         "UICorner truly clips by rounded shape and "
                         "GroupTransparency propagates to descendants.")
    ap.add_argument("--shadow-mode", choices=["hard", "stacked"], default="hard",
                    help="hard: single 1-2px UIStroke depth ring (default; "
                         "cheap, hard outline). stacked: 6 concentric Frames at "
                         "decreasing alpha approximating Gaussian blur — true "
                         "soft shadow visible. Cost: 6 extra Frames per shadow "
                         "layer per shadowed element. Skipped for elements with "
                         "overflow:hidden (shadow would be clipped). "
                         "")
    ap.add_argument("--shadow-wrap-owners", action="store_true",
                    help="Wrap each shadow-bearing element in a <Owner>_Box "
                         "Frame; owner moves inside, shadow Frames become "
                         "siblings of owner WITHIN the wrapper. Cleans up "
                         "explorer hierarchy and lets layout containers see "
                         "one item per element instead of N×(1+shadow_layers). "
                         "Required to safely use --infer-layouts on shadow-"
                         "heavy grids (shop). Off by default; enable per-"
                         "screen until validated everywhere.")
    ap.add_argument("--gradient-oklab-midpoints", type=int, default=0,
                    help="N intermediate stops per gradient pair, computed "
                         "in OKLab (perceptually-uniform color space). "
                         "Mitigates Roblox UIGradient's linear-RGB blend "
                         "producing darker midtones than browser sRGB blend. "
                         "0=off, 2=good for warm-cool blends, "
                         "3=very dense, mostly indistinguishable from 2. "
                         "Recommend 2 for validation/master-frame.")
    args = ap.parse_args()

    w, h = args.root_size.lower().split("x")
    TREE_PATH = args.tree
    OUT_PATH = args.out
    VIEWPORT_W = int(w)
    VIEWPORT_H = int(h)
    SCREENGUI_NAME = args.name
    TRANSPARENT_ROOT = args.transparent_root
    DISPLAY_ORDER = args.display_order
    STRIP_BG_FRAMES = args.strip_bg_frames
    INFER_LAYOUTS = args.infer_layouts
    INFLATE_TEXT_ROWS = args.inflate_text_rows
    ROOT_FIT = args.root_fit
    TEXT_MODE = args.text_mode
    STROKE_MODE = args.stroke_mode
    CLIP_MODE = args.clip_mode
    SHADOW_MODE = args.shadow_mode
    GRADIENT_OKLAB_MIDPOINTS = args.gradient_oklab_midpoints
    SHADOW_WRAP_OWNERS = args.shadow_wrap_owners
    if args.asset_manifest:
        with open(args.asset_manifest) as f:
            ASSET_MANIFEST = json.load(f)

    tree = json.load(open(TREE_PATH))

    if INFLATE_TEXT_ROWS:
        inflate_text_rows(tree)
    if STRIP_BG_FRAMES:
        root_area = tree["rect"]["w"] * tree["rect"]["h"]
        strip_decorative_bgs(tree, root_area)
    root_area = tree["rect"]["w"] * tree["rect"]["h"]
    match_geometric_icons(tree, root_area)
    if INFER_LAYOUTS:
        infer_layouts(tree)

    src = build_source(tree)
    out_dir = os.path.dirname(OUT_PATH)
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)
    with open(OUT_PATH, "w") as f:
        f.write(src)
    size = os.path.getsize(OUT_PATH)
    print("Wrote {}: {:,} bytes ({} lines)".format(
        OUT_PATH, size, src.count("\n")))


if __name__ == "__main__":
    main()
