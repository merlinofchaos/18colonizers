#!/usr/bin/env python3
"""Check the game's colors for color-vision accessibility.

  python3 tools/color-check.py

For the companies (data/companies.json) and the goods (data/goods.json, colors from tools/lib.mjs's GOODS_ART), it
simulates protanopia, deuteranopia and tritanopia (Machado, Oliveira and Fernandes 2009, full severity) and reports
every pair that comes closer than 10 in CIEDE2000 (under about 10, two flat colors start to look alike at a glance;
under 5, they are hard to tell apart). Companies also carry their symbol and two-letter ID, and goods their icon, so a
close pair is not fatal, but it is worth knowing. It also gives the contrast of each company's ink on its color
(WCAG: 4.5 is good for small text, 3 for large text and symbols).
"""
import importlib.util
import itertools
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("fm", ROOT / "tools/filament-match.py")
fm = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fm)

MACHADO = {
    "normal": None,
    "protanopia": ((0.152286, 1.052583, -0.204868), (0.114503, 0.786281, 0.099216), (-0.003882, -0.048116, 1.051998)),
    "deuteranopia": ((0.367322, 0.860646, -0.227968), (0.280085, 0.672501, 0.047413), (-0.011820, 0.042940, 0.968881)),
    "tritanopia": ((1.255528, -0.076749, -0.178779), (-0.078411, 0.930809, 0.147602), (0.004733, 0.691367, 0.303900)),
}


def see(rgb, kind):
    m = MACHADO[kind]
    if m is None:
        return rgb
    lin = [fm.lin(c) for c in rgb]
    return tuple(fm.unlin(max(0.0, min(1.0, sum(m[i][j] * lin[j] for j in range(3))))) for i in range(3))


def luminance(rgb):
    r, g, b = (fm.lin(c) for c in rgb)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((luminance(a), luminance(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def pairs(title, colors):
    print(f"\n{title}: pairs closer than 10 (CIEDE2000)")
    for kind in MACHADO:
        close = []
        for (a, ca), (b, cb) in itertools.combinations(colors.items(), 2):
            d = fm.de2000(fm.lab(see(fm.rgb(ca), kind)), fm.lab(see(fm.rgb(cb), kind)))
            if d < 10:
                close.append(f"{a}/{b} {d:.1f}")
        print(f"  {kind:13} " + (", ".join(sorted(close, key=lambda s: float(s.split()[-1]))) or "none"))


def main():
    cos = json.load(open(ROOT / "data/companies.json"))["companies"]
    pairs("Companies", {c["id"]: c["color"] for c in cos})
    print("\nCompanies: contrast of the ink (symbol and ID) on the company color")
    for c in cos:
        r = contrast(fm.rgb(c["color"]), fm.rgb(c["ink"]))
        print(f"  {c['id']}  {c['color']} / {c['ink']}  {r:4.1f}" + ("" if r >= 4.5 else "  large text only" if r >= 3 else "  LOW"))
    art = (ROOT / "tools/lib.mjs").read_text()
    goods = {g: re.search(g + r': \{ color: "(#[0-9A-Fa-f]{6})"', art).group(1) for g in ("brick", "lumber", "bread", "iron", "gold")}
    pairs("Goods", goods)


if __name__ == "__main__":
    main()
