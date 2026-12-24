# Releasing

The launcher reads the mod's version from the Release's tag, and looks for `adv_moves-<version>.zip` in it.

1. A pull request sets the version in `adv_moves/manifest.json` and turns the CHANGELOG's "Unreleased" heading into the version with the day's date.
2. Before it merges: `scripts/preflight.sh`, and every driver in `adv_moves/tests/drivers/` on the five games (CONTRIBUTING.md), with the mod taken from the built zip:

       tools/release.sh dist/
       unzip dist/adv_moves-<version>.zip -d <folder>
       DRIVER_MODS=none tools/driver.sh <driver> <folder>/adv_moves

3. After the merge, from a fresh clone of `main`: `tools/release.sh --github dist/`. It writes the zip, `sha256sums.txt` and `dist/index-listing/mods/gpicart@adv_moves/`.
4. The Release is created as a **draft**: tag `v<version>` on the merge commit, not a pre-release, with the zip and `sha256sums.txt`. The owner publishes it.
5. Once it is public, a pull request to the mod index sends `index-listing/mods/gpicart@adv_moves/`. Its fixed fields and description live in `docs/dev/index-listing/adv_moves/`.
