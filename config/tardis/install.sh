#!/bin/sh
# Install the tardis CLI into ~/bin as a symlink (live edits, no reinstall).
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
DEST=${1:-"$HOME/bin"}

mkdir -p "$DEST"
chmod +x "$ROOT/bin/tardis" "$ROOT/bin/welcome" "$ROOT/theme/gen.py"
ln -sfn "$ROOT/bin/tardis" "$DEST/tardis"

printf 'linked %s -> %s\n' "$DEST/tardis" "$ROOT/bin/tardis"
printf 'try: tardis status\n'
