#!/usr/bin/env python3
"""Match the game's print colors to the filaments on hand.

  python3 tools/filament-match.py [tracker.csv]

Reads the filament tracker (tracker.csv: Color, Adjective, Type, Brand, Hex, Amount %, Specialty, Notes)
and the game's colors (the goods, the companies, and the printed pieces), and prints, for each color the game needs, the closest filaments by
CIEDE2000 (how different two colors look: under 2 hard to tell apart, 2 to 5 close, 5 to 10 clearly different but the
same family, over 10 a different color). Specialty filaments (glow, glitter, silk, color change, multi-color) and
spools under 25% are listed separately or skipped.

It also estimates two-filament blends for Snapmaker Full Spectrum, averaging the two in linear light by layer ratio.
That is the right model for side walls seen from arm's length, where thin alternating layers blend optically. It is
only an estimate: Full Spectrum mixes well only with semi-translucent filament, and opaque filament shows its own color.
"""
import csv
import math
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def rgb(h):
    h = h.strip().lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def unlin(c):
    c = 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055
    return max(0, min(255, round(c * 255)))


def lab(c):
    r, g, b = (lin(x) for x in c)
    x, y, z = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047, 0.2126 * r + 0.7152 * g + 0.0722 * b, (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
    f = lambda t: t ** (1 / 3) if t > 216 / 24389 else (24389 / 27 * t + 16) / 116
    fx, fy, fz = f(x), f(y), f(z)
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)


def de2000(a, b):
    L1, a1, b1 = a
    L2, a2, b2 = b
    C1, C2 = math.hypot(a1, b1), math.hypot(a2, b2)
    Cb = (C1 + C2) / 2
    G = 0.5 * (1 - math.sqrt(Cb ** 7 / (Cb ** 7 + 25 ** 7)))
    a1p, a2p = (1 + G) * a1, (1 + G) * a2
    C1p, C2p = math.hypot(a1p, b1), math.hypot(a2p, b2)
    h1p, h2p = math.degrees(math.atan2(b1, a1p)) % 360, math.degrees(math.atan2(b2, a2p)) % 360
    dL, dC = L2 - L1, C2p - C1p
    dh = 0 if C1p * C2p == 0 else (h2p - h1p if abs(h2p - h1p) <= 180 else h2p - h1p - 360 if h2p > h1p else h2p - h1p + 360)
    dH = 2 * math.sqrt(C1p * C2p) * math.sin(math.radians(dh / 2))
    Lb, Cbp = (L1 + L2) / 2, (C1p + C2p) / 2
    hb = h1p + h2p if C1p * C2p == 0 else ((h1p + h2p) / 2 if abs(h1p - h2p) <= 180 else (h1p + h2p + 360) / 2 if h1p + h2p < 360 else (h1p + h2p - 360) / 2)
    T = 1 - 0.17 * math.cos(math.radians(hb - 30)) + 0.24 * math.cos(math.radians(2 * hb)) + 0.32 * math.cos(math.radians(3 * hb + 6)) - 0.2 * math.cos(math.radians(4 * hb - 63))
    SL = 1 + 0.015 * (Lb - 50) ** 2 / math.sqrt(20 + (Lb - 50) ** 2)
    SC, SH = 1 + 0.045 * Cbp, 1 + 0.015 * Cbp * T
    RT = -2 * math.sqrt(Cbp ** 7 / (Cbp ** 7 + 25 ** 7)) * math.sin(math.radians(60 * math.exp(-(((hb - 275) / 25) ** 2))))
    return math.sqrt((dL / SL) ** 2 + (dC / SC) ** 2 + (dH / SH) ** 2 + RT * (dC / SC) * (dH / SH))


def blend(c1, c2, w):
    return tuple(unlin(w * lin(x) + (1 - w) * lin(y)) for x, y in zip(c1, c2))


def spools(path):
    out = []
    for r in csv.DictReader(open(path)):
        hexes = re.findall(r"[0-9A-Fa-f]{6}", r.get("Hex") or "")
        if not hexes:
            continue
        amt = re.findall(r"\d+", r.get("Amount %") or "")
        spec = (r.get("Specialty") or "").strip().lower()
        name = " ".join(x for x in (r.get("Color", "").strip(), r.get("Adjective", "").strip()) if x)
        out.append({"name": f"{name} ({r.get('Brand', '').strip()} {r.get('Type', '').strip().upper()})", "hex": "#" + hexes[0].upper(),
                    "plain": len(hexes) == 1 and spec in ("", "matte", "translucent", "sparkle"), "spec": spec,
                    "translucent": spec == "translucent", "amt": int(amt[0]) if amt else 100})
    return out


def needs():
    """The colors the game prints: the goods (tools/lib.mjs GOODS_ART), the companies (data/companies.json), and the
    pieces and inlays below. Each with what uses it."""
    import json
    seen = {}
    art = (ROOT / "tools/lib.mjs").read_text()
    for g in ("brick", "lumber", "bread", "iron", "gold"):
        m = re.search(g + r': \{ color: "(#[0-9A-Fa-f]{6})"', art)
        seen.setdefault(m.group(1).upper(), set()).add(f"{g.title()}: hexes and cubes")
    for c in json.load(open(ROOT / "data/companies.json"))["companies"]:
        seen.setdefault(c["color"].upper(), set()).add(f"{c['id']}: markers, tokens and company box")
    for h, use in (("#0353BA", "Sea frame"), ("#D6D6D6", "Settlements"), ("#8A5C45", "Roads; the Gold inlay"),
                   ("#FFFEFA", "Inlays on Brick, Lumber, Iron; par discs"), ("#50311E", "The Bread inlay")):
        seen.setdefault(h, set()).add(use)
    return seen


def main(path):
    sp = [s for s in spools(path) if s["amt"] >= 25]
    plain = [s for s in sp if s["plain"]]
    for h, uses in needs().items():
        t = lab(rgb(h))
        ranked = sorted(plain, key=lambda s: de2000(t, lab(rgb(s["hex"]))))
        print(f"\n{h}  {'; '.join(sorted(uses))}")
        for s in ranked[:3]:
            print(f"   {de2000(t, lab(rgb(s['hex']))):5.1f}  {s['hex']}  {s['name']}" + (f", {s['spec']}" if s["spec"] else "") + (f", {s['amt']}% left" if s["amt"] < 50 else ""))
        best = de2000(t, lab(rgb(ranked[0]["hex"])))
        if best > 5:   # a blend may do better
            pairs = []
            for i, a in enumerate(plain):
                for b in plain[i + 1:]:
                    for w in (0.25, 1 / 3, 0.5, 2 / 3, 0.75):
                        c = blend(rgb(a["hex"]), rgb(b["hex"]), w)
                        pairs.append((de2000(t, lab(c)), w, a, b, c))
            d, w, a, b, c = min(pairs, key=lambda p: p[0])
            if d < best - 2:
                ratio = f"{round(w * 12)}:{round((1 - w) * 12)}".replace("3:9", "1:3").replace("4:8", "1:2").replace("6:6", "1:1").replace("8:4", "2:1").replace("9:3", "3:1")
                print(f"   blend {d:4.1f}  {a['name']} + {b['name']}, {ratio} by layers, gives about #{''.join(f'{x:02X}' for x in c)}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else ROOT / "tracker.csv")
