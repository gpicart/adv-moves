# Working on this repository

Advance Moves is developed here, in the open: every change is a pull request to `main`. These are the rules a pull request follows.

## The rules

- **English.** Code, comments, docs, commit messages and pull requests are in English.
- **No private name or address.** Commits are made with a GitHub no-reply address (`<id>+<login>@users.noreply.github.com`), as author and as committer.
- **No ROM and nothing extracted from one**: no ROM, save, state, cache or game data. The player supplies their own ROM. Facts the mod needs about the games are typed by hand.
- **Never touch the engine.** Public hooks first; patches (permission `engine_internals`) only where no hook exists.
- **No file over 1 MiB**, and no screenshots or mock-ups in the repository.
- **One squashed commit per pull request.**
- **A feature starts with a plan** in `docs/dev/`. Bug fixes and very small changes skip this.
- **What the player sees is written down.** A change the player can notice adds its line to `CHANGELOG.md` and updates the README in the same pull request.

## Layout

- `adv_split/`, `adv_fairy/`, `adv_movesets/`, `adv_items/`, `adv_learn/`: a mod each (`manifest.json`, `main.lua`, `src/`, `tests/`). Their tests are `<mod>/tests/*_test.lua`; they run on LuaJIT from the repository's root, with gen1recomp's modules taken from `.upstream/`.
- `adv_moves/`: the pack, a manifest that names the five and no code.
- `shared/`: the code more than one mod uses, and its tests. Each mod carries a copy of the files it needs in `src/shared/`: change the file in `shared/`, run `tools/sync_shared.sh`, commit both.
- `tools/`: the engine pin (`upstream.sh`), the game driver (`driver.sh`), the public and identity checks. `upstream.sh` and `driver.sh` are shared as they are with gpicart/adv-challenge: a change to one goes to both.
- `docs/dev/`: plans, how to release ([releasing.md](docs/dev/releasing.md)), the mod index entry.

## Before a pull request

    scripts/preflight.sh --title "<title>" --body-file <body.md>   # before opening it
    scripts/preflight.sh --pr <number>                             # before asking for the merge

It merges `origin/main` into the branch, then runs `luacheck .`, every suite (`scripts/test.sh`), `tools/public_check.sh` and `tools/identity_check.sh`.

## Drivers

A driver plays the real game headless with the mod installed. It needs the player's own ROMs:

    tools/upstream.sh
    EMERALD_ROM=<path> tools/driver.sh adv_split/tests/drivers/categories.lua
    VERSION=firered FIRERED_ROM=<path> tools/driver.sh adv_split/tests/drivers/categories.lua
    VERSION=leafgreen LEAFGREEN_ROM=<path> tools/driver.sh adv_split/tests/drivers/categories.lua
    VERSION=ruby RUBY_ROM=<path> tools/driver.sh adv_split/tests/drivers/categories.lua
    VERSION=sapphire SAPPHIRE_ROM=<path> tools/driver.sh adv_split/tests/drivers/categories.lua
    EMERALD_ROM=<path> tools/driver.sh shared/tests/drivers/regions.lua ../adv-across-the-sea/adv_across_the_sea

`DRIVER_MODS="adv_split adv_movesets"` installs only those. `shared/tests/drivers/parts.lua` checks what any set of them does, and `shared/tests/drivers/elsewhere.lua` the four people that other mods can have work for them.

Each game is imported once into the LOVE identity `adv-mods-drivers` and reused after that. LOVE 11.5 and xvfb are needed (`apt-get install love luajit xvfb`).
