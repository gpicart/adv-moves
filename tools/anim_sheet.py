#!/usr/bin/env python3
"""Joins the pictures of tests/drivers/new_moves_anim.lua, one per move.

usage: anim_sheet.py <SHOT_DIR> <out dir>   (needs Pillow)
"""
import collections
import glob
import os
import re
import sys

from PIL import Image

COLUMNS, WIDTH = 6, 240


def sheet(paths, out):
    frames = [Image.open(p).convert("RGB") for p in sorted(paths)]
    height = frames[0].height * WIDTH // frames[0].width
    rows = (len(frames) + COLUMNS - 1) // COLUMNS
    page = Image.new("RGB", (COLUMNS * (WIDTH + 4), rows * (height + 4)))
    for i, frame in enumerate(frames):
        small = frame.resize((WIDTH, height), Image.NEAREST)
        page.paste(small, (i % COLUMNS * (WIDTH + 4), i // COLUMNS * (height + 4)))
    page.save(out)
    print(out)


def main():
    shots, out = sys.argv[1], sys.argv[2]
    groups = collections.defaultdict(list)
    for path in glob.glob(os.path.join(shots, "*_anim_*_*.png")):
        groups[re.sub(r"_\d+\.png$", "", os.path.basename(path))].append(path)
    os.makedirs(out, exist_ok=True)
    for name, paths in sorted(groups.items()):
        sheet(paths, os.path.join(out, name + ".png"))


main()
