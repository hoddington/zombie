#!/usr/bin/env python3
"""Packs the tree sprites in assets/trees/source (tree_<species><view>.png,
views 0001 to 0003) into one atlas the game reads: assets/trees/tree_atlas.png
plus tree_atlas.json (grid size and, per cell, where the trunk meets the
ground). Needs Pillow. Run from the repo root: python3 tools/make_tree_atlas.py
"""
import json
import pathlib
import re

import numpy as np
from PIL import Image, ImageFilter

CELL = 256
SRC = pathlib.Path("assets/trees/source")
OUT = pathlib.Path("assets/trees")

def bleed(im):
    """Gives transparent pixels the colour of nearby leaves (alpha unchanged),
    so filtering and mipmaps do not draw a dark fringe around the tree."""
    rgba = np.asarray(im).astype(np.float32)
    a = rgba[..., 3:4] / 255.0
    out = rgba[..., :3].copy()
    filled = a[..., 0] > 0.5
    pre = Image.fromarray(np.uint8(np.clip(rgba[..., :3] * a, 0, 255)))
    cov = Image.fromarray(np.uint8(a[..., 0] * 255))
    for radius in (2, 6, 16):
        pb = np.asarray(pre.filter(ImageFilter.GaussianBlur(radius))).astype(np.float32)
        cb = np.asarray(cov.filter(ImageFilter.GaussianBlur(radius))).astype(np.float32)[..., None] / 255.0
        ok = (cb[..., 0] > 0.01) & ~filled
        out[ok] = pb[ok] / cb[ok]
        filled = filled | ok
    rgba[..., :3] = np.where(a > 0.5, rgba[..., :3], out)
    return Image.fromarray(np.uint8(np.clip(rgba, 0, 255)), "RGBA")


files = sorted(p for p in SRC.glob("tree_*.png") if re.fullmatch(r"tree_[a-z]000[1-9]\.png", p.name))
species = sorted({p.name[5] for p in files})
views = sorted({int(p.name[9]) for p in files})
cols = len(views) * 2  # two species per atlas row
rows = (len(species) + 1) // 2
atlas = Image.new("RGBA", (cols * CELL, rows * CELL), (0, 0, 0, 0))
cells = {}
for p in files:
    s = species.index(p.name[5])
    v = views.index(int(p.name[9]))
    col = (s % 2) * len(views) + v
    row = s // 2
    im = Image.open(p).convert("RGBA").resize((CELL, CELL), Image.LANCZOS)
    atlas.paste(bleed(im), (col * CELL, row * CELL))
    alpha = im.getchannel("A").point(lambda a: 255 if a > 64 else 0)
    bbox = alpha.getbbox() or (0, 0, CELL, CELL)
    cells[p.name[5] + str(int(p.name[9]))] = {"index": row * cols + col, "base": round(bbox[3] / CELL, 4)}
atlas.save(OUT / "tree_atlas.png")
meta = {"cols": cols, "rows": rows, "species": species, "views": views, "cells": cells}
(OUT / "tree_atlas.json").write_text(json.dumps(meta, indent="\t") + "\n")
print(f"{len(files)} sprites, {len(species)} species -> {cols}x{rows} atlas")
