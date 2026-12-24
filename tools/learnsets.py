#!/usr/bin/env python3
"""Build adv_moves' level-up lists from the later games (MOVESETS ADVANCE).

Inputs:
  --pokeapi DIR   PokeAPI CSVs (pokemon_moves.csv, moves.csv,
                  pokemon_stats.csv, pokemon_types.csv), from
                  https://github.com/PokeAPI/pokeapi data/v2/csv
  --dump FILE...  what tools/learnsets/adv_dump prints on each ROM, Emerald
                  first, then FireRed (tools/learnsets.sh runs it)
Outputs:
  --out FILE      adv_moves/src/data/learnsets.lua
  --report FILE   docs/dev/learnsets.md, the review table

Rules (docs/dev/moves-plan.md, PR 8):
  1. The list is the newest game that has the species: Scarlet/Violet, else
     Sword/Shield, else Brilliant Diamond/Shining Pearl. Only moves 1-354
     (the moves the Gen 3 games have) are kept.
  2. Levels follow the Gen 3 pace of the species: the new level times the
     median of ROM level / new level over the moves both lists teach
     (between 0.8 and 2). A species with no shared move takes the median
     pace of all. A move learned "on evolution" (level 0) is learned at
     the evolution level.
  3. Nothing is learned after level 65.
  4. At most 20 moves, what the engine's move relearner reads: the first
     level 1 moves give way.
  5. --keep: what happens to a move the ROM's list has and the new one
     dropped (often for a Gen 4+ move Gen 3 lacks). "stab" (default) keeps
     the damaging moves of the species' own type, at the ROM's level;
     "none" keeps nothing; "all" keeps every one.
"""
import argparse
import csv
import collections
import os

NEWEST = [27, 26, 25, 22, 21, 20, 23]  # SV (+DLC), SwSh (+DLC), BDSP
MAX_LEVEL = 65
MAX_ROWS = 20  # MAX_LEVEL_UP_MOVES in the engine's move_learn.lua
PACE_MIN = 0.8
PACE_MAX = 2.0
LAST_MOVE = 354


def read_csv(path):
    with open(path, newline="") as f:
        return list(csv.DictReader(f))


def read_dump(path):
    """The lines tools/learnsets/adv_dump prints: MV (moves) and LS
    (species: dex, name, learnset, level-1 moves, evolutions, types, TM/HM
    moves, egg moves, tutor moves)."""
    rom, names, info = {}, {}, {}
    with open(path) as f:
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if parts[0] == "MV":
                move_id, name, kind, power = parts[1:5]
                names[int(move_id)] = name
                info[name] = {"id": int(move_id), "type": kind,
                              "power": int(power or 0)}
            elif parts[0] == "LS":
                parts += [""] * (11 - len(parts))
                (dex, name, learn, first, evos, types, tmhm, eggs,
                 tutors) = parts[1:10]
                learnset = []
                for item in learn.split():
                    level, move = item.split(":")
                    learnset.append((int(level), move))
                evolutions = []
                for evo in filter(None, evos.split(";")):
                    evolutions.append(dict(kv.split("=", 1)
                                           for kv in evo.split(",")))
                rom[int(dex)] = {
                    "name": name, "learnset": learnset,
                    "first": first.split(), "evolutions": evolutions,
                    "types": types.split(), "tmhm": tmhm.split(),
                    "eggs": eggs.split(), "tutors": tutors.split(),
                }
    return rom, names, info


LEVEL_UP, EGG, TUTOR, MACHINE = 1, 2, 3, 4


def newest_lists(rows):
    """dex -> (group, {method: [(level, move id)]}) for the newest group
    that has the species' level-up list."""
    by_mon = collections.defaultdict(
        lambda: collections.defaultdict(lambda: collections.defaultdict(list)))
    for r in rows:
        mon = int(r["pokemon_id"])
        group = int(r["version_group_id"])
        if mon > 386 or group not in NEWEST:
            continue
        method = int(r["pokemon_move_method_id"])
        by_mon[mon][group][method].append((int(r["level"]),
                                           int(r["move_id"])))
    out = {}
    for mon, groups in by_mon.items():
        for group in NEWEST:
            if groups.get(group, {}).get(LEVEL_UP):
                out[mon] = (group, groups[group])
                break
    return out


def evolution_levels(rom):
    """dex -> the level its pre-evolution evolves into it (level methods)."""
    by_name = {row["name"]: dex for dex, row in rom.items()}
    levels = {}
    for row in rom.values():
        for evo in row["evolutions"]:
            target = by_name.get(evo.get("species"))
            level = int(evo.get("level") or evo.get("param") or 0)
            if target and evo.get("method", "").startswith("LEVEL") and level:
                levels[target] = level
    return levels


def median(values):
    values = sorted(values)
    n = len(values)
    if n == 0:
        return None
    mid = n // 2
    return values[mid] if n % 2 else (values[mid - 1] + values[mid]) / 2


def pace(best, rom_level):
    """The species' Gen 3 pace: median of ROM level / new level over the
    moves both lists teach after level 1, kept between PACE_MIN and
    PACE_MAX."""
    ratios = [rom_level[m] / lv for m, lv in best.items()
              if m in rom_level and lv > 1 and rom_level[m] > 1]
    k = median(ratios)
    if k is None:
        return None
    return min(max(k, PACE_MIN), PACE_MAX)


def kept(row, best, info, mode):
    """The ROM moves the new list dropped that --keep brings back."""
    out = {}
    if mode == "none":
        return out
    for level, move in [(1, m) for m in row["first"]] + row["learnset"]:
        if move in best or move in out:
            continue
        data = info.get(move, {})
        if mode == "all" or (data.get("power", 0) > 0
                             and data.get("type") in row["types"]):
            out[move] = level
    return out


def build(rom, names, info, newest, evo_level, mode):
    out, paces = {}, {}
    for dex in sorted(rom):
        row = rom[dex]
        group, methods = newest[dex]
        best = {}
        for level, move in methods[LEVEL_UP]:
            if move > LAST_MOVE or move not in names:
                continue
            if level == 0:
                level = evo_level.get(dex, 1)
            name = names[move]
            if name not in best or level < best[name]:
                best[name] = level
        rom_level = {}
        for level, move in row["learnset"]:
            rom_level.setdefault(move, level)
        for move in row["first"]:
            rom_level.setdefault(move, 1)
        paces[dex] = pace(best, rom_level)
        out[dex] = {"name": row["name"], "group": group, "best": best,
                    "kept": kept(row, best, info, mode)}
    known = [k for k in paces.values() if k]
    default = median(known)
    for dex, row in out.items():
        k = paces[dex] or default
        evo = evo_level.get(dex)
        moves = []
        for move, level in row.pop("best").items():
            if level <= 1 or level == evo:
                new = level
            else:
                new = round(level * k)
            moves.append((min(max(new, 1), MAX_LEVEL), level, move))
        for move, level in row.pop("kept").items():
            moves.append((min(level, MAX_LEVEL), level, move))
        moves.sort(key=lambda m: (m[0], m[1]))
        row["pace"] = k
        # The relearner reads 20 rows: the oldest level 1 moves give way.
        row["moves"] = [(lv, m) for lv, _, m in moves][-MAX_ROWS:]
    return out


def teachables(roms, names, newest):
    """What each species gains by TM/HM, tutor and egg: the newest game's
    machine and tutor moves among the Gen 3 games' TM, HM and tutor moves,
    and its egg moves among moves 1-354; never what the ROMs already give."""
    machine, tutor = set(), set()
    for rom in roms:
        for row in rom.values():
            machine.update(row["tmhm"])
            tutor.update(row["tutors"])
    out = {}
    for dex in sorted(roms[0]):
        _, methods = newest[dex]
        have_teach, have_egg = set(), set()
        for rom in roms:
            have_teach.update(rom[dex]["tmhm"], rom[dex]["tutors"])
            have_egg.update(rom[dex]["eggs"])
        modern = {names[m] for _, m in methods.get(MACHINE, []) +
                  methods.get(TUTOR, []) if m in names}
        eggs = {names[m] for _, m in methods.get(EGG, []) if m in names}
        out[dex] = {
            "tm": sorted((modern & machine) - have_teach),
            "tutor": sorted((modern & tutor) - machine - have_teach),
            "egg": sorted(eggs - have_egg),
        }
    return out


GROUP_NAME = {27: "SV", 26: "SV", 25: "SV", 22: "SwSh", 21: "SwSh",
              20: "SwSh", 23: "BDSP"}


def wrap(items, indent):
    lines, line = [], indent
    for item in items:
        if len(line) + len(item) + 2 > 78 and line.strip():
            lines.append(line.rstrip())
            line = indent
        line += item + ", "
    if line.strip():
        lines.append(line.rstrip())
    return lines


def write_lua(path, data, teach):
    lines = [
        "-- Generated by tools/learnsets.py; do not edit by hand.",
        "-- MOVESETS ADVANCE.  levels: species -> {{level, MOVE}}, the whole",
        "-- level-up list (level 1 moves first), source game in the comment.",
        "-- tm, tutor, egg: species -> moves ADDED to what the ROM gives.",
        "return {",
        "  levels = {",
    ]
    for dex in sorted(data):
        row = data[dex]
        lines.append("    %s = { -- %d, %s" % (row["name"], dex,
                                                GROUP_NAME[row["group"]]))
        lines += wrap(['{%d, "%s"}' % (lv, m) for lv, m in row["moves"]],
                      "      ")
        lines.append("    },")
    lines.append("  },")
    for key in ("tm", "tutor", "egg"):
        lines.append("  %s = {" % key)
        for dex in sorted(teach):
            moves = teach[dex][key]
            if not moves:
                continue
            head = "    %s = { " % data[dex]["name"]
            body = ", ".join('"%s"' % m for m in moves) + " },"
            if len(head) + len(body) <= 78:
                lines.append(head + body)
            else:
                lines.append(head.rstrip())
                lines += wrap(['"%s"' % m for m in moves], "      ")
                lines.append("    },")
        lines.append("  },")
    lines.append("}")
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


def pretty(move):
    return move.replace("_", " ").title()


def write_report(path, rom, data, teach):
    lines = [
        "# MOVESETS ADVANCE: what each species learns",
        "",
        "Generated by `tools/learnsets.py` (rules in its header and in",
        "docs/dev/moves-plan.md, PR 8). Per species: the game the level-up",
        "list comes from, the level-up moves it gains and loses against the",
        "ROM, the new list, and the moves it gains by TM/HM, tutor and egg",
        "(it never loses any of those).",
        "",
    ]
    totals = collections.Counter()
    rows = []
    for dex in sorted(data):
        row = data[dex]
        old = {m for _, m in rom[dex]["learnset"]} | set(rom[dex]["first"])
        new = {m for _, m in row["moves"]}
        totals["adds"] += len(new - old)
        totals["drops"] += len(old - new)
        for key in ("tm", "tutor", "egg"):
            totals[key] += len(teach[dex][key])

        def names(moves):
            return ", ".join(pretty(m) for m in sorted(moves)) or "-"
        full = ", ".join("%d %s" % (lv, pretty(m)) for lv, m in row["moves"])
        rows.append("| %d | %s | %s | %s | %s | %s | %s | %s | %s |" % (
            dex, row["name"].title(), GROUP_NAME[row["group"]],
            names(new - old), names(old - new), full,
            names(teach[dex]["tm"]), names(teach[dex]["tutor"]),
            names(teach[dex]["egg"])))
    lines += [
        "Totals: level-up +%d / -%d moves; TM/HM +%d, tutor +%d, egg +%d." % (
            totals["adds"], totals["drops"], totals["tm"], totals["tutor"],
            totals["egg"]),
        "",
        "| # | Species | From | Level-up adds | Level-up drops | New level-up"
        " list | TM/HM adds | Tutor adds | Egg adds |",
        "| --- | --- | --- | --- | --- | --- | --- | --- | --- |",
    ] + rows
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--pokeapi", required=True)
    ap.add_argument("--dump", required=True, nargs="+",
                    help="adv_dump output, Emerald first, then FR/LG")
    ap.add_argument("--out", required=True)
    ap.add_argument("--report")
    ap.add_argument("--keep", choices=["stab", "none", "all"], default="stab")
    args = ap.parse_args()
    dumps = [read_dump(path) for path in args.dump]
    rom, names, info = dumps[0]
    newest = newest_lists(read_csv(os.path.join(args.pokeapi,
                                                "pokemon_moves.csv")))
    data = build(rom, names, info, newest, evolution_levels(rom), args.keep)
    teach = teachables([d[0] for d in dumps], names, newest)
    write_lua(args.out, data, teach)
    if args.report:
        write_report(args.report, rom, data, teach)


if __name__ == "__main__":
    main()
