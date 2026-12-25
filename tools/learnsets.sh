#!/usr/bin/env bash
# Rebuilds adv_movesets/src/MovesetData.lua and docs/dev/learnsets.md
# (MOVESETS ADVANCE) from PokeAPI's CSVs and the ROMs' own lists.
#
#   EMERALD_ROM=... FIRERED_ROM=... tools/learnsets.sh [--keep stab|none|all]
#
# Needs tools/upstream.sh first, love and xvfb-run (as tools/driver.sh).
# PokeAPI's CSVs are cached in $POKEAPI_DIR (default /tmp/adv-pokeapi).
set -euo pipefail
cd "$(dirname "$0")/.."
: "${EMERALD_ROM:?set EMERALD_ROM}"
: "${FIRERED_ROM:?set FIRERED_ROM}"
POKEAPI_DIR="${POKEAPI_DIR:-/tmp/adv-pokeapi}"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

mkdir -p "$POKEAPI_DIR"
for f in pokemon_moves moves; do
  if [ ! -s "$POKEAPI_DIR/$f.csv" ]; then
    curl -fsSL -o "$POKEAPI_DIR/$f.csv" \
      "https://raw.githubusercontent.com/PokeAPI/pokeapi/master/data/v2/csv/$f.csv"
  fi
done

for game in emerald firered; do
  VERSION=$game DRIVER_MODS=none xvfb-run -a tools/driver.sh \
    tools/learnsets/quit.lua tools/learnsets/adv_dump > "$WORK/$game.log" 2>&1 || true
  grep -E '^(LS|MV)	' "$WORK/$game.log" > "$WORK/$game.tsv"
  if [ "$(grep -c '^LS' "$WORK/$game.tsv")" -ne 386 ]; then
    echo "learnsets.sh: the $game dump has no 386 species; log: $WORK/$game.log" >&2
    trap - EXIT
    exit 1
  fi
done

python3 -I tools/learnsets.py --pokeapi "$POKEAPI_DIR" \
  --dump "$WORK/emerald.tsv" "$WORK/firered.tsv" \
  --new-ids adv_movesets/src/newmoves/Ids.lua --new-rows tools/learnsets/newmoves.tsv \
  --out adv_movesets/src/MovesetData.lua --report docs/dev/learnsets.md "$@"
echo "learnsets.sh: wrote adv_movesets/src/MovesetData.lua and docs/dev/learnsets.md"
