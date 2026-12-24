#!/usr/bin/env python3
"""Joins the pictures of tests/drivers/new_moves_anim.lua, two files per move:
<name>.gif, at the game's speed, and <name>.png, a sheet to look at the frames.

usage: anim_gif.py <SHOT_DIR> <out dir> [step]   (needs Pillow)
step is the driver's ADV_STEP: game frames between two pictures (2).
"""
import collections
import glob
import os
import re
import sys

from PIL import Image

GAME_FPS = 60
GIF_WIDTH, HOLD_MS = 512, 700
COLUMNS, SHEET_WIDTH, SHEET_MAX = 6, 240, 30


def load(path, width):
    image = Image.open(path).convert("RGB")
    return image.resize((width, image.height * width // image.width), Image.NEAREST)


def durations(count, step):
    """Milliseconds per picture. A GIF counts in 10 ms, so the rest is carried."""
    ends = [round((i + 1) * step * 100 / GAME_FPS) for i in range(count)]
    times = [(end - start) * 10 for start, end in zip([0] + ends, ends)]
    times[-1] += HOLD_MS
    return times


def gif(paths, step, out):
    frames = [load(p, GIF_WIDTH).quantize(255, dither=Image.Dither.NONE) for p in paths]
    frames[0].save(out, save_all=True, append_images=frames[1:],
                   duration=durations(len(frames), step), loop=0)
    print(out)


def sheet(paths, out):
    every = -(-len(paths) // SHEET_MAX)
    frames = [load(p, SHEET_WIDTH) for p in paths[::every]]
    height = frames[0].height
    rows = -(-len(frames) // COLUMNS)
    page = Image.new("RGB", (COLUMNS * (SHEET_WIDTH + 4), rows * (height + 4)))
    for i, frame in enumerate(frames):
        page.paste(frame, (i % COLUMNS * (SHEET_WIDTH + 4), i // COLUMNS * (height + 4)))
    page.save(out)


def main():
    shots, out = sys.argv[1], sys.argv[2]
    step = int(sys.argv[3]) if len(sys.argv) > 3 else 2
    groups = collections.defaultdict(list)
    for path in glob.glob(os.path.join(shots, "*_anim_*_*.png")):
        groups[re.sub(r"_\d+\.png$", "", os.path.basename(path))].append(path)
    os.makedirs(out, exist_ok=True)
    for name, paths in sorted(groups.items()):
        paths.sort()
        gif(paths, step, os.path.join(out, name + ".gif"))
        sheet(paths, os.path.join(out, name + ".png"))


main()
