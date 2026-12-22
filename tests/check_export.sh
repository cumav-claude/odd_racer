#!/bin/sh
# Does the exported game have the same tracks as the project? (Godot's text-to-binary conversion once dropped
# every list: no item boxes, ramps or tunnels.)  Usage: GODOT=path/to/godot tests/check_export.sh build/web/index.pck
G="${GODOT:-godot}"; ROOT=$(cd "$(dirname "$0")/.." && pwd); PCK=$(realpath "$1"); T=$(mktemp -d)
"$G" --headless --path "$ROOT" -s "$ROOT/tests/track_settings.gd" 2>/dev/null | grep ^SETTING > "$T/project"
(cd "$T" && "$G" --headless --main-pack "$PCK" -s "$ROOT/tests/track_settings.gd" 2>/dev/null | grep ^SETTING > "$T/export")
if [ -s "$T/project" ] && diff "$T/project" "$T/export"; then echo "RESULT: OK, $(wc -l < "$T/export") settings match"; else echo "RESULT: PROBLEMS"; exit 1; fi
