#!/usr/bin/env bash
# Made by Claude (2026-12-20). Any agent or person may run or edit it.
# Copies the flattened image Krita stores inside every .kra (mergedimage.png)
# to prototype/flask.png, then lets Godot reimport it. Works while Krita is open.
# Usage: prototype/tools/export_flask.sh [path/to/flask-vN.kra]   (default: newest version)
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
src="${1:-$(ls "$here"/../scientist-art/concepts/glass-flask/flask-v*.kra | sort -V | tail -1)}"
echo "KRA → flask.png: $src"
unzip -p "$src" mergedimage.png > "$here/flask.png"
godot --headless --path "$here" --import >/dev/null 2>&1
