"""
extract.py: opens an HTML page in Chromium and writes the sizes and styles of everything under #root to tree.json.
MIT licence, see ../../LICENSE.md.
"""
import argparse
import asyncio
import json
import os
import sys
from pathlib import Path
from playwright.async_api import async_playwright

EXTRACTOR = r"""
(selector) => {
  const root = selector ? document.querySelector(selector) : document.getElementById('root');
  if (!root) return null;

  const toPascal = (s) => {
    if (!s) return '';
    return String(s).replace(/[^a-zA-Z0-9]+/g, ' ').trim()
      .split(/\s+/).map(w => w ? w[0].toUpperCase() + w.slice(1) : '').join('');
  };

  const splitTopLevel = (s, sep) => {
    const out = [];
    let depth = 0, buf = '';
    for (const c of s) {
      if (c === '(') depth++;
      else if (c === ')') depth--;
      if (c === sep && depth === 0) { out.push(buf.trim()); buf = ''; }
      else buf += c;
    }
    if (buf.trim()) out.push(buf.trim());
    return out;
  };

  const parseGradientLayer = (layer) => {
    const mL = layer.match(/^linear-gradient\(([^]+)\)$/);
    const mRL = layer.match(/^repeating-linear-gradient\(([^]+)\)$/);
    const mR = layer.match(/^radial-gradient\(([^]+)\)$/);
    const mC = layer.match(/^conic-gradient\(([^]+)\)$/);
    if (!mL && !mRL && !mR && !mC) return null;
    const inner = (mL || mRL || mR || mC)[1];
    const parts = splitTopLevel(inner, ',');
    let deg = 180;
    let stops = parts;
    if (mL || mRL) {
      const head = parts[0] || '';
      if (/^[-\d.]+deg$/.test(head)) { deg = parseFloat(head); stops = parts.slice(1); }
      else if (/^to\s+/.test(head)) {
        const m = { 'to top': 0, 'to right': 90, 'to bottom': 180, 'to left': 270,
                    'to top right': 45, 'to bottom right': 135,
                    'to bottom left': 225, 'to top left': 315 };
        if (head in m) { deg = m[head]; stops = parts.slice(1); }
      }
    } else if (mR) {
      const head = parts[0] || '';
      if (/^(circle|ellipse|closest|farthest|\d|-\d|[\d.]+px|[\d.]+%)/i.test(head)
          || /\bat\b/.test(head)) {
        stops = parts.slice(1);
      }
    } else if (mC) {
      const head = parts[0] || '';
      const fromMatch = head.match(/^from\s+([-\d.]+)deg/);
      if (fromMatch) { deg = parseFloat(fromMatch[1]); stops = parts.slice(1); }
      else if (/\bat\b/.test(head)) { stops = parts.slice(1); }
    }
    const colors = [];
    for (const raw of stops) {
      let s = raw;
      const posRe = /\s+(-?[\d.]+(?:%|px|em|rem|deg)?)\s*$/;
      let lastPos = null;
      let m;
      while ((m = s.match(posRe))) {
        const tok = m[1];
        if (tok.endsWith('%')) lastPos = parseFloat(tok) / 100;
        else lastPos = null;  // px/em/etc — drop, can't normalize without bbox
        s = s.replace(posRe, '');
      }
      const parsed = parseColor(s.trim());
      if (parsed) {
        if (lastPos !== null) parsed.pos = Math.max(0, Math.min(1, lastPos));
        colors.push(parsed);
      }
    }
    if (colors.length === 0) return null;
    if (mL) return { kind: 'linear', deg, colors };
    if (mRL) return { kind: 'repeating-linear', deg, colors };
    if (mR) return { kind: 'radial', colors };
    return { kind: 'conic', deg, colors };  // marker for Phase B rasterization
  };

  const parseBgImage = (bg) => {
    if (!bg || bg === 'none') return { grad: null, fallbackBg: null, conicMarker: null };
    const layers = splitTopLevel(bg, ',').map(parseGradientLayer).filter(Boolean);
    let grad = null, conicMarker = null;
    for (const l of layers) {
      if (l.kind === 'linear' && l.colors.length >= 2) {
        grad = { deg: l.deg, colors: l.colors }; break;
      }
    }
    if (!grad) {
      const conic = layers.find(l => l.kind === 'conic');
      if (conic) {
        conicMarker = { deg: conic.deg, colors: conic.colors };
      }
    }
    let fallbackBg = null;
    if (!grad) {
      for (const l of layers) {
        if (l.kind === 'radial' && l.colors.length >= 2) {
          grad = { deg: 135, colors: [l.colors[0], l.colors[l.colors.length - 1]] };
          break;
        }
      }
      if (!grad) {
        for (const l of layers) {
          if (l.kind === 'radial') {
            const pick = l.colors.find(c => c.a > 0.1) || l.colors[0];
            if (pick) { fallbackBg = pick; break; }
          }
        }
      }
    }
    let fallbackBgFromStripe = false;
    if (!grad && !fallbackBg) {
      for (const l of layers) {
        if (l.kind === 'repeating-linear') {
          const opaque = l.colors.filter(c => (c.a ?? 1) > 0.5);
          if (opaque.length >= 2) {
            grad = { deg: l.deg, colors: [opaque[0], opaque[opaque.length - 1]] };
          } else if (opaque.length >= 1) {
            fallbackBg = opaque[0]; fallbackBgFromStripe = true;
          }
          break;
        }
      }
    }
    return { grad, fallbackBg, conicMarker, fallbackBgFromStripe };
  };

  const parseShadowLayer = (layer) => {
    const lt = layer.trim();
    const isInset = /\binset\b/.test(lt);
    const cleaned = lt.replace(/\binset\b/, '').trim();
    const colorMatch = cleaned.match(/(rgba?\([^)]+\)|#[0-9a-fA-F]+|[a-z]+)/);
    if (!colorMatch) return null;
    const colorStr = colorMatch[0];
    const color = parseColor(colorStr);
    if (!color) return null;
    const rest = cleaned.replace(colorStr, '').trim();
    const nums = rest.match(/-?[\d.]+/g) || [];
    const px = nums.map(parseFloat);
    return {
      offX: px[0] || 0,
      offY: px[1] || 0,
      blur: px[2] || 0,
      spread: px[3] || 0,
      color,
      inset: isInset,
    };
  };

  const parseBoxShadow = (bs) => {
    if (!bs || bs === 'none') return null;
    const layers = splitTopLevel(bs, ',').map(parseShadowLayer).filter(Boolean);
    if (layers.length === 0) return null;
    const outer = layers.filter(l => !l.inset);
    const inset = layers.filter(l => l.inset);
    if (outer.length === 0 && inset.length === 0) return null;
    const primary = outer[0] || layers[0];
    return {
      offX: primary.offX,
      offY: primary.offY,
      blur: primary.blur,
      spread: primary.spread,
      color: primary.color,
      layers: outer,        // all non-inset shadows
      insetLayers: inset,   // all inset shadows
    };
  };

  const _canvas = document.createElement('canvas');
  _canvas.width = _canvas.height = 1;
  const _ctx = _canvas.getContext('2d', { willReadFrequently: true });
  const resolveColor = (raw) => {
    if (!raw) return null;
    try {
      _ctx.clearRect(0, 0, 1, 1);
      _ctx.fillStyle = '#00000000';  // reset to transparent black
      _ctx.fillStyle = raw;
      _ctx.fillRect(0, 0, 1, 1);
      const d = _ctx.getImageData(0, 0, 1, 1).data;
      return { r: d[0], g: d[1], b: d[2], a: d[3] / 255 };
    } catch (e) { return null; }
  };
  const parseColor = (s) => {
    if (!s) return null;
    const m = s.match(/rgba?\((\d+),\s*(\d+),\s*(\d+)(?:,\s*([\d.]+))?\)/);
    if (m) {
      return {
        r: parseInt(m[1]), g: parseInt(m[2]), b: parseInt(m[3]),
        a: m[4] !== undefined ? parseFloat(m[4]) : 1.0
      };
    }
    return resolveColor(s);
  };

  const directText = (el) => {
    let t = '';
    for (const node of el.childNodes) {
      if (node.nodeType === 3) t += node.textContent;
    }
    return t.replace(/\s+/g, ' ').trim();
  };

  const INLINE_FMT = new Set(['b','i','u','strong','em','s','sup','sub','mark','br','span']);
  const isInlineTextNode = (node) => {
    if (node.nodeType === 3) return true;
    if (node.nodeType !== 1) return false;
    const tag = node.tagName.toLowerCase();
    if (tag === 'br') return true;  // leaf — emits newline
    if (INLINE_FMT.has(tag)) return [...node.childNodes].every(isInlineTextNode);
    return false;
  };
  const isPureInlineText = (el) => {
    if (el.children.length === 0) return false;  // handled by plain text path
    for (const child of el.children) {
      if (!isInlineTextNode(child)) return false;
    }
    return true;
  };
  const buildRichText = (el) => {
    let s = '';
    for (const n of el.childNodes) {
      if (n.nodeType === 3) {
        s += n.textContent;
      } else if (n.nodeType === 1) {
        const tag = n.tagName.toLowerCase();
        if (tag === 'br') s += '\n';
        else if (tag === 'b' || tag === 'strong') s += `<b>${buildRichText(n)}</b>`;
        else if (tag === 'i' || tag === 'em') s += `<i>${buildRichText(n)}</i>`;
        else if (tag === 'u') s += `<u>${buildRichText(n)}</u>`;
        else if (tag === 's') s += `<s>${buildRichText(n)}</s>`;
        else if (tag === 'span') {
          const cs = getComputedStyle(n);
          const cm = cs && cs.color && cs.color.match(/rgba?\(([\d.]+)[, ]+([\d.]+)[, ]+([\d.]+)/);
          if (cm) {
            s += `<font color="rgb(${Math.round(+cm[1])},${Math.round(+cm[2])},${Math.round(+cm[3])})">${buildRichText(n)}</font>`;
          } else {
            s += buildRichText(n);
          }
        }
        else s += buildRichText(n);
      }
    }
    return s.replace(/[ \t]+/g, ' ').replace(/ *\n */g, '\n').trim();
  };

  const nameSet = new WeakMap(); // per-parent sibling counter
  const nextName = (parent, base) => {
    let counts = nameSet.get(parent);
    if (!counts) { counts = {}; nameSet.set(parent, counts); }
    counts[base] = (counts[base] || 0) + 1;
    return counts[base] === 1 ? base : `${base}${counts[base]}`;
  };

  const deriveBaseName = (el, idx) => {
    const dn = el.getAttribute('data-name');
    if (dn) return toPascal(dn);
    if (el.id) return toPascal(el.id);
    if (el.className && typeof el.className === 'string') {
      const first = el.className.split(/\s+/)[0];
      if (first) return toPascal(first);
    }
    const tag = el.tagName.toLowerCase();
    const tagBase = { div: 'Frame', span: 'Span', p: 'Para', button: 'Btn',
                       img: 'Image', svg: 'Svg', h1: 'Title', h2: 'Heading',
                       h3: 'Heading', h4: 'Label', section: 'Section', header: 'Header',
                       footer: 'Footer', ul: 'List', li: 'Item' }[tag] || 'Node';
    return `${tagBase}${idx}`;
  };

  const TRANSFORM_MAP = new Map();
  const TRANSFORM_RESTORE = [];
  for (const el of root.querySelectorAll('*')) {
    const tf = getComputedStyle(el).transform;
    if (tf && tf !== 'none') {
      TRANSFORM_MAP.set(el, tf);
      TRANSFORM_RESTORE.push({el, saved: el.style.transform});
      el.style.transform = 'none';
    }
  }
  {
    const tf = getComputedStyle(root).transform;
    if (tf && tf !== 'none') {
      TRANSFORM_MAP.set(root, tf);
      TRANSFORM_RESTORE.push({el: root, saved: root.style.transform});
      root.style.transform = 'none';
    }
  }

  const walk = (el, parent, idx) => {
    const cs = getComputedStyle(el);
    const rect = el.getBoundingClientRect();
    if (rect.width <= 0 || rect.height <= 0) return null;
    const visibility = cs.visibility;
    if (visibility === 'hidden') return null;
    const opaque = parseFloat(cs.opacity || '1');
    if (opaque === 0) return null;
    const savedTransform = TRANSFORM_MAP.get(el);
    if (savedTransform &&
        (savedTransform.includes('scale(0)') ||
         savedTransform.includes('matrix(0,') ||
         /matrix\(0[, ]/.test(savedTransform))) {
      return null;
    }

    const base = deriveBaseName(el, idx);
    const name = nextName(parent, base);

    const bgRaw = parseColor(cs.backgroundColor);
    const bgImg = parseBgImage(cs.backgroundImage);
    const bgGrad = bgImg.grad;
    const conicMarker = bgImg.conicMarker;  // Phase B rasterization flag
    const boxShadow = parseBoxShadow(cs.boxShadow);
    let bg = bgRaw;
    if ((!bg || bg.a < 0.01) && bgImg.fallbackBg) bg = bgImg.fallbackBg;
    if (bgImg.fallbackBgFromStripe) bg = bgImg.fallbackBg;
    const color = parseColor(cs.color);

    const bTopW = parseFloat(cs.borderTopWidth) || 0;
    const bRW = parseFloat(cs.borderRightWidth) || 0;
    const bBW = parseFloat(cs.borderBottomWidth) || 0;
    const bLW = parseFloat(cs.borderLeftWidth) || 0;
    const brColor = parseColor(cs.borderTopColor);
    const borderW = bTopW;
    const uniformBorder = (cs.borderTopWidth === cs.borderRightWidth
                           && cs.borderRightWidth === cs.borderBottomWidth
                           && cs.borderBottomWidth === cs.borderLeftWidth
                           && borderW > 0);
    const bBw = bBW;
    const borderBottomOnly = (!uniformBorder && bBw > 0
                              && bTopW === 0 && bRW === 0 && bLW === 0);
    const borderBottom = borderBottomOnly
        ? { w: bBw, color: parseColor(cs.borderBottomColor) }
        : null;
    let borders = null;
    if (!uniformBorder && !borderBottomOnly
        && (bTopW > 0 || bRW > 0 || bBW > 0 || bLW > 0)) {
      borders = {
        top:    bTopW > 0 ? { w: bTopW, color: parseColor(cs.borderTopColor) }    : null,
        right:  bRW > 0   ? { w: bRW,   color: parseColor(cs.borderRightColor) }  : null,
        bottom: bBW > 0   ? { w: bBW,   color: parseColor(cs.borderBottomColor) } : null,
        left:   bLW > 0   ? { w: bLW,   color: parseColor(cs.borderLeftColor) }   : null,
      };
    }

    const parseCorner = (raw, dim) => {
      if (typeof raw !== 'string') return { px: 0, scale: null };
      const t = raw.trim();
      if (t.endsWith('%')) {
        const pct = parseFloat(t) || 0;
        return { px: dim * pct / 100, scale: pct / 100 };
      }
      return { px: parseFloat(t) || 0, scale: null };
    };
    const elemW = el.getBoundingClientRect ? el.getBoundingClientRect().width : 0;
    const elemH = el.getBoundingClientRect ? el.getBoundingClientRect().height : 0;
    const cTL = parseCorner(cs.borderTopLeftRadius, Math.min(elemW, elemH));
    const cTR = parseCorner(cs.borderTopRightRadius, Math.min(elemW, elemH));
    const cBR = parseCorner(cs.borderBottomRightRadius, Math.min(elemW, elemH));
    const cBL = parseCorner(cs.borderBottomLeftRadius, Math.min(elemW, elemH));
    const crTL = cTL.px, crTR = cTR.px, crBR = cBR.px, crBL = cBL.px;
    const cr = Math.max(crTL, crTR, crBR, crBL);
    const cornerUniform = (crTL === crTR && crTR === crBR && crBR === crBL);
    const cornerRadii = (!cornerUniform && cr > 0)
        ? { tl: crTL, tr: crTR, br: crBR, bl: crBL }
        : null;
    let cornerRadiusScale = null;
    if (cornerUniform && cTL.scale !== null
        && cTL.scale === cTR.scale
        && cTR.scale === cBR.scale
        && cBR.scale === cBL.scale) {
      cornerRadiusScale = Math.min(1, cTL.scale);
    }

    const opacity = parseFloat(cs.opacity);

    const fontSize = parseFloat(cs.fontSize);
    const fontWeight = cs.fontWeight;
    const fontFamily = cs.fontFamily;
    const textAlign = cs.textAlign;

    const fontStyle = cs.fontStyle || 'normal';

    let lineHeight = null;
    const lhRaw = cs.lineHeight;
    if (lhRaw && lhRaw !== 'normal') {
      const lhPx = parseFloat(lhRaw);
      if (!isNaN(lhPx) && fontSize > 0) {
        lineHeight = lhPx / fontSize;
      }
    }

    const whiteSpace = cs.whiteSpace || 'normal';
    const textOverflow = cs.textOverflow || 'clip';

    let textShadow = null;
    const tsRaw = cs.textShadow;
    if (tsRaw && tsRaw !== 'none') {
      const stopStrs = [];
      let depth = 0, start = 0;
      for (let i = 0; i < tsRaw.length; i++) {
        const ch = tsRaw[i];
        if (ch === '(') depth++;
        else if (ch === ')') depth--;
        else if (ch === ',' && depth === 0) {
          stopStrs.push(tsRaw.slice(start, i).trim());
          start = i + 1;
        }
      }
      if (start < tsRaw.length) stopStrs.push(tsRaw.slice(start).trim());
      const stops = [];
      for (const s of stopStrs) {
        const m = s.match(/(rgba?\([^)]+\))\s+([-\d.]+)px\s+([-\d.]+)px(?:\s+([-\d.]+)px)?/);
        if (m) {
          stops.push({
            color: parseColor(m[1]),
            offsetX: parseFloat(m[2]) || 0,
            offsetY: parseFloat(m[3]) || 0,
            blur: parseFloat(m[4]) || 0,
          });
        }
      }
      if (stops.length > 0) {
        textShadow = {
          color: stops[0].color,
          offsetX: stops[0].offsetX,
          offsetY: stops[0].offsetY,
          blur: stops[0].blur,
          stops,
        };
      }
    }

    let rotation = 0;
    let scale = 1;
    let translateX = 0, translateY = 0;
    const tf = TRANSFORM_MAP.get(el) || cs.transform;
    if (tf && tf !== 'none' && tf.startsWith('matrix')) {
      const m = tf.match(/matrix\(([^)]+)\)/);
      if (m) {
        const parts = m[1].split(',').map(s => parseFloat(s.trim()));
        if (parts.length >= 4) {
          const a = parts[0], b = parts[1], c = parts[2], d = parts[3];
          const radians = Math.atan2(b, a);
          rotation = radians * 180 / Math.PI;
          if (Math.abs(rotation) < 0.01) rotation = 0;
          const sx = Math.sqrt(a * a + b * b);
          const sy = Math.sqrt(c * c + d * d);
          const sUniform = (sx + sy) / 2;
          if (Math.abs(sUniform - 1) > 0.005) scale = sUniform;
        }
        if (parts.length >= 6) {
          translateX = parts[4] || 0;
          translateY = parts[5] || 0;
        }
      }
    }

    const display = cs.display;
    const flexDir = cs.flexDirection;
    const justify = cs.justifyContent;
    const alignItems = cs.alignItems;
    const gap = parseFloat(cs.gap) || 0;
    const flexWrap = cs.flexWrap || 'nowrap';

    const pad = {
      t: parseFloat(cs.paddingTop) || 0,
      r: parseFloat(cs.paddingRight) || 0,
      b: parseFloat(cs.paddingBottom) || 0,
      l: parseFloat(cs.paddingLeft) || 0,
    };

    const zIndex = cs.zIndex === 'auto' ? null : parseInt(cs.zIndex);

    const overflowHidden = (cs.overflow === 'hidden'
                            || cs.overflowX === 'hidden'
                            || cs.overflowY === 'hidden');

    let oxScroll = (cs.overflowX === 'scroll' || cs.overflowX === 'auto');
    let oyScroll = (cs.overflowY === 'scroll' || cs.overflowY === 'auto');
    if (oxScroll && el.scrollWidth <= el.clientWidth + 1) oxScroll = false;
    if (oyScroll && el.scrollHeight <= el.clientHeight + 1) oyScroll = false;
    const overflowScroll = (oxScroll || oyScroll)
        ? { x: oxScroll, y: oyScroll }
        : null;

    const tagName = el.tagName.toLowerCase();
    let iconShape = null;
    if (tagName === 'svg') {
      const lines = el.querySelectorAll('line');
      const paths = el.querySelectorAll('path');
      if (lines.length >= 2 && paths.length === 0) {
        iconShape = 'close-x';
      } else if (paths.length === 1 && lines.length === 0) {
        const d = paths[0].getAttribute('d') || '';
        const mCount = (d.match(/[Mm]/g) || []).length;
        const lCount = (d.match(/[Ll]/g) || []).length;
        const hasArc = /[AaCcQqSsTt]/.test(d); // arcs / bezier curves
        const aspect = rect.height > 0 ? rect.width / rect.height : 1;
        const isSquare = aspect >= 0.85 && aspect <= 1.15;
        const isShortPath = d.length <= 50;
        const hasVert = /[Vv]/.test(d);
        const hasHoriz = /[Hh]/.test(d);
        if (mCount === 2 && lCount === 2 && !hasArc && !hasVert && !hasHoriz
            && isSquare && isShortPath) {
          iconShape = 'close-x';
        } else {
          iconShape = 'path-glyph';
        }
      } else if (paths.length >= 1) {
        iconShape = 'path-glyph';
      }
    }
    if (tagName === 'svg') {
      const NATIVE = new Set(['svg', 'circle', 'rect', 'text', 'g', 'line']);
      const hasComplex = Array.from(el.querySelectorAll('*')).some(
        (e) => !NATIVE.has(e.tagName.toLowerCase()));
      if (hasComplex || iconShape === 'close-x') {
        return {
          tag: 'svg', name,
          rect: { x: rect.x, y: rect.y, w: rect.width, h: rect.height },
          styles: {
            bg, bgGrad: null, color,
            borderW: uniformBorder ? borderW : 0,
            borderColor: uniformBorder ? brColor : null,
            cornerRadius: cr, opacity,
            fontSize: 0, fontWeight: '400', fontFamily: '', textAlign: '',
            display: 'block', flexDir: 'row', justify: '', alignItems: '', gap: 0,
            zIndex, iconShape,
          },
          text: null, richText: null, isIconPlaceholder: true,
          children: [],
        };
      }
    }

    if (['circle', 'rect', 'text', 'line'].includes(tagName)) {
      const fillAttr = cs.fill || el.getAttribute('fill');
      const strokeAttr = cs.stroke || el.getAttribute('stroke');
      const strokeW = parseFloat(cs.strokeWidth || el.getAttribute('stroke-width') || '0') || 0;
      const parsedFill = (fillAttr && fillAttr !== 'none') ? parseColor(fillAttr) : null;
      const parsedStroke = (strokeAttr && strokeAttr !== 'none') ? parseColor(strokeAttr) : null;
      if (parsedFill) bg = parsedFill;
      let svgCr = cr;
      if (tagName === 'rect') {
        svgCr = parseFloat(el.getAttribute('rx') || '0') || svgCr;
      } else if (tagName === 'circle') {
        const r = parseFloat(el.getAttribute('r') || '0') || 0;
        svgCr = Math.max(r, Math.max(rect.width, rect.height));  // big enough to fully round
      }
      return {
        tag: 'svg-' + tagName, name,
        rect: { x: rect.x, y: rect.y, w: rect.width, h: rect.height },
        styles: {
          bg, bgGrad: null, color: parsedFill || color,
          borderW: strokeW > 0 && parsedStroke ? strokeW : 0,
          borderColor: parsedStroke,
          cornerRadius: svgCr, opacity,
          fontSize: parseFloat(cs.fontSize) || 0,
          fontWeight: cs.fontWeight || '400',
          fontFamily: cs.fontFamily || '',
          textAlign: el.getAttribute('text-anchor') === 'middle' ? 'center' : 'start',
          display: 'block', flexDir: 'row', justify: '', alignItems: '', gap: 0,
          zIndex,
        },
        text: tagName === 'text' ? (el.textContent || null) : null,
        richText: null, isIconPlaceholder: false,
        children: [],
      };
    }

    const pureInline = isPureInlineText(el);
    const richStr = pureInline ? buildRichText(el) : null;
    let textStr = null;
    if (!pureInline) {
      if (el.children.length === 0) {
        textStr = directText(el);
      } else {
        const direct = Array.from(el.childNodes)
          .filter(n => n.nodeType === Node.TEXT_NODE)
          .map(n => n.textContent)
          .join('')
          .trim();
        if (direct) textStr = direct;
      }
    }
    if (textStr && /[\u{1F000}-\u{1FFFF}\u{2600}-\u{27BF}]/u.test(textStr)) {
      textStr = textStr.replace(/([\u{1F000}-\u{1FFFF}\u{2600}-\u{27BF}])(?=[^\s])/gu, '$1 ');
    }

    const textTransform = cs.textTransform || 'none';
    const textDecorationLine = cs.textDecorationLine || 'none';
    const bgClipText = (cs.webkitBackgroundClip === 'text' || cs.backgroundClip === 'text');

    const node = {
      tag: el.tagName.toLowerCase(),
      name,
      rect: { x: rect.x, y: rect.y, w: rect.width, h: rect.height },
      styles: {
        bg, bgGrad, color,
        borderW: uniformBorder ? borderW : 0,
        borderColor: uniformBorder ? brColor : null,
        cornerRadius: cr,
        cornerRadii,
        cornerRadiusScale,
        opacity,
        fontSize, fontWeight, fontFamily, textAlign,
        display, flexDir, justify, alignItems, gap,
        flexWrap,
        zIndex,
        boxShadow,
        conicMarker,
        textTransform,
        textDecorationLine,
        bgClipText,
        borderBottom,
        borders,
        iconShape,
        overflowHidden,
        overflowScroll,
        pad,
        fontStyle,
        lineHeight,
        whiteSpace,
        textOverflow,
        textShadow,
        rotation,
        scale,
        translateX, translateY,
      },
      imgSrc: (el.tagName.toLowerCase() === 'img') ? (el.getAttribute('src') || null) : null,
      inputType: (el.tagName.toLowerCase() === 'input')
                  ? (el.getAttribute('type') || 'text').toLowerCase() : null,
      placeholder: (el.tagName.toLowerCase() === 'input')
                  ? (el.getAttribute('placeholder') || '') : null,
      inputValue: (el.tagName.toLowerCase() === 'input')
                  ? (el.value || el.getAttribute('value') || '') : null,
      text: textStr,
      richText: richStr,
      isIconPlaceholder: false,
      children: [],
    };

    if (!pureInline) {
      let ci = 0;
      for (const child of el.children) {
        const c = walk(child, el, ci);
        if (c) { node.children.push(c); ci++; }
      }
    }

    const synthPseudo = (which) => {
      const ps = getComputedStyle(el, '::' + which);
      const content = ps.content;
      if (!content || content === 'none' || content === 'normal') return null;
      if (ps.position !== 'absolute') return null;
      const pw = parseFloat(ps.width) || 0;
      const ph = parseFloat(ps.height) || 0;
      if (pw <= 0 || ph <= 0) return null;
      const left = parseFloat(ps.left) || 0;
      const top = parseFloat(ps.top) || 0;
      const psRect = { x: rect.x + left, y: rect.y + top, w: pw, h: ph };
      const psBg = parseColor(ps.backgroundColor);
      const psBr = parseFloat(ps.borderTopLeftRadius) || 0;
      const psBT = parseFloat(ps.borderTopWidth) || 0;
      const psBR = parseFloat(ps.borderRightWidth) || 0;
      const psBB = parseFloat(ps.borderBottomWidth) || 0;
      const psBL = parseFloat(ps.borderLeftWidth) || 0;
      const psBorderUniform = (ps.borderTopWidth === ps.borderRightWidth
                                && ps.borderRightWidth === ps.borderBottomWidth
                                && ps.borderBottomWidth === ps.borderLeftWidth
                                && psBT > 0);
      const psBw = psBorderUniform ? psBT : 0;
      const psBc = psBorderUniform ? parseColor(ps.borderTopColor) : null;
      const psBorders = (!psBorderUniform && (psBT > 0 || psBR > 0 || psBB > 0 || psBL > 0))
        ? {
            top:    psBT > 0 ? { w: psBT, color: parseColor(ps.borderTopColor) }    : null,
            right:  psBR > 0 ? { w: psBR, color: parseColor(ps.borderRightColor) }  : null,
            bottom: psBB > 0 ? { w: psBB, color: parseColor(ps.borderBottomColor) } : null,
            left:   psBL > 0 ? { w: psBL, color: parseColor(ps.borderLeftColor) }   : null,
          }
        : null;
      const psShadow = parseBoxShadow(ps.boxShadow);
      const psOpacity = parseFloat(ps.opacity);
      const psZIdx = ps.zIndex && ps.zIndex !== 'auto' ? parseInt(ps.zIndex) : null;
      return {
        tag: 'div',
        name: name + (which === 'before' ? 'Before' : 'After'),
        rect: psRect,
        styles: {
          bg: psBg, bgGrad: null,
          color: { r: 255, g: 255, b: 255, a: 1 },
          borderW: psBw, borderColor: psBc,
          cornerRadius: psBr, cornerRadii: null,
          opacity: isNaN(psOpacity) ? 1 : psOpacity,
          fontSize: 0, fontWeight: '400', fontFamily: '', textAlign: '',
          display: 'block', flexDir: 'row', justify: '', alignItems: '', gap: 0,
          flexWrap: '',
          zIndex: psZIdx, boxShadow: psShadow,
          conicMarker: null,
          textTransform: 'none', textDecorationLine: 'none',
          bgClipText: false, borderBottom: null, borders: psBorders,
          iconShape: null,
          overflowHidden: false, overflowScroll: null,
          pad: { t: 0, r: 0, b: 0, l: 0 },
          fontStyle: 'normal', lineHeight: null,
          whiteSpace: 'normal', textOverflow: 'clip',
          textShadow: null,
          rotation: 0, scale: 1,
          translateX: 0, translateY: 0,
        },
        imgSrc: null, inputType: null, placeholder: null, inputValue: null,
        text: null, richText: null, isIconPlaceholder: false,
        children: [],
      };
    };
    const before = synthPseudo('before');
    if (before) node.children.unshift(before);  // ::before renders behind content
    const after = synthPseudo('after');
    if (after) node.children.push(after);  // ::after renders in front of content

    const hasGradient = bgGrad && bgGrad.colors && bgGrad.colors.length >= 2;
    if (node.text && hasGradient && !bgClipText) {
        const synthTextChild = {
            tag: 'span', name: 'Text',
            rect: { x: node.rect.x, y: node.rect.y, w: node.rect.w, h: node.rect.h },
            styles: Object.assign({}, node.styles, {
                bg: { r: 0, g: 0, b: 0, a: 0 },
                bgGrad: null,
                boxShadow: null,
                cornerRadius: 0,
                borderW: 0,
                borderColor: null,
                bgClipText: false,
                overflowHidden: false,
                translateX: 0, translateY: 0, rotation: 0, scale: 1,
            }),
            text: node.text,
            richText: null,
            isIconPlaceholder: false,
            children: [],
        };
        node.children.push(synthTextChild);
        node.text = null;
    }

    const hasIconChild = node.children.some(c =>
        c.isIconPlaceholder || c.tag === 'svg' || (c.tag && c.tag.startsWith('svg-')));
    if (node.text && hasIconChild && display === 'flex') {
        let iconRight = node.rect.x;
        for (const c of node.children) {
            const isIc = c.isIconPlaceholder || c.tag === 'svg' || (c.tag && c.tag.startsWith('svg-'));
            if (isIc) {
                const rightEdge = c.rect.x + c.rect.w;
                if (rightEdge > iconRight) iconRight = rightEdge;
            }
        }
        const gapPx = gap || 4;
        const textX = iconRight + gapPx;
        const textW = Math.max(1, node.rect.x + node.rect.w - textX);
        const synthText = {
            tag: 'span', name: 'TextNode',
            rect: { x: textX, y: node.rect.y, w: textW, h: node.rect.h },
            styles: Object.assign({}, node.styles, {
                bg: { r: 0, g: 0, b: 0, a: 0 },
                boxShadow: null,
                cornerRadius: 0,
                borderW: 0,
                borderColor: null,
                translateX: 0, translateY: 0, rotation: 0, scale: 1,
            }),
            text: node.text,
            richText: null,
            isIconPlaceholder: false,
            children: [],
        };
        node.children.push(synthText);
        node.text = null;
    }
    return node;
  };

  const result = walk(root, document.body, 0);
  for (const entry of TRANSFORM_RESTORE) {
    entry.el.style.transform = entry.saved;
  }
  return result;
}
"""

def parse_viewport(s):
    w, h = s.lower().split("x")
    return {"width": int(w), "height": int(h)}

async def run(args):
    src = Path(args.src).resolve()
    if not src.exists():
        print(f"ERROR: source not found: {src}", file=sys.stderr); sys.exit(1)
    out = Path(args.out).resolve()
    out.parent.mkdir(parents=True, exist_ok=True)
    viewport = parse_viewport(args.viewport)
    executable = args.exec or os.environ.get("PLAYWRIGHT_CHROMIUM")

    async with async_playwright() as p:
        browser = await p.chromium.launch(executable_path=executable)
        ctx = await browser.new_context(viewport=viewport)
        page = await ctx.new_page()
        url = f"file://{src}" + (f"?{args.query}" if args.query else "")
        await page.goto(url)
        await page.wait_for_load_state("networkidle")
        await asyncio.sleep(args.wait)
        tree = await page.evaluate(EXTRACTOR, args.root_selector)
        await browser.close()

    if tree is None:
        print(f"ERROR: root selector not found: {args.root_selector!r}", file=sys.stderr)
        sys.exit(1)

    def count(n):
        return 1 + sum(count(c) for c in n["children"])
    def depth(n):
        return 1 + max((depth(c) for c in n["children"]), default=0)

    with open(out, "w") as f:
        json.dump(tree, f, indent=2)
    print(f"Wrote {out}: {count(tree)} nodes, max depth {depth(tree)}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--src", required=True, help="Path to bundled HTML")
    ap.add_argument("--out", required=True, help="Output tree.json path")
    ap.add_argument("--query", default="", help="Optional URL query string (without leading ?), e.g. screen=shop")
    ap.add_argument("--root-selector", default=None,
                    help='CSS selector for walk root (defaults to "#root")')
    ap.add_argument("--viewport", default="1440x900", help="e.g. 1440x900")
    ap.add_argument("--wait", type=float, default=5.0, help="Seconds after networkidle")
    ap.add_argument("--exec", default=None,
                    help="Chromium executable (default: Playwright's own, or $PLAYWRIGHT_CHROMIUM)")
    args = ap.parse_args()
    asyncio.run(run(args))

if __name__ == "__main__":
    main()
