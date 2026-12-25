#!/usr/bin/env bash
# Writes docs/new-moves.md, the list of the new moves, from their records
# (adv_movesets/src/newmoves/).  Usage: tools/new_moves_table.sh
set -euo pipefail
cd "$(dirname "$0")/.."
"${LUA:-luajit}" tools/new_moves_table.lua > docs/new-moves.md
echo "docs/new-moves.md written"
