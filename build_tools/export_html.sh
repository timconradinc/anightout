#!/bin/sh
# Build the web version as ONE standalone page: export/index.html (+ export/settings.json).
# Godot's raw web export goes to build_tools/web_export first; it's bundled into a single page.
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Users/conrad/Library/Application Support/craft-anything/engines/godot/Godot_v4.4.1-stable.app/Contents/MacOS/Godot}"
python3 -I build_tools/make_settings.py
mkdir -p build_tools/web_export export
"$GODOT" --headless --path . --export-release "Web" build_tools/web_export/index.html > /dev/null 2>&1
python3 -I build_tools/make_single_html.py build_tools/web_export export/index.html
