#!/usr/bin/env bash
# Writes the Web export preset (export_presets.cfg is git-ignored) and exports a
# release build without the godot_ai editor addon. Threads are disabled so the build
# runs on hosts without cross-origin isolation headers, such as GitHub Pages. The loading
# bar of the page is styled with godot-web-loading.css, and godot-web-recovery.js caps the pixel ratio and
# restarts the game with a lighter profile when the browser loses the WebGL context.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

: "${GODOT:?GODOT must point to the Godot executable}"
project_dir="${1:?usage: godot-export-web.sh <project_dir> <output_dir>}"
output_dir="${2:?usage: godot-export-web.sh <project_dir> <output_dir>}"

mkdir -p "$output_dir"
output_dir="$(cd "$output_dir" && pwd)"
loading_css="$(tr -d '\r\n\t' < "$script_dir/godot-web-loading.css")"
recovery_js="$(tr -d '\r\n\t' < "$script_dir/godot-web-recovery.js")"

source "$script_dir/godot-export-filter.sh"

cat > "$project_dir/export_presets.cfg" <<PRESET
[preset.0]

name="Web"
platform="Web"
runnable=true
export_filter="all_resources"
include_filter=""
exclude_filter="${export_exclude_filter}"
export_path=""

[preset.0.options]

variant/extensions_support=false
variant/thread_support=false
vram_texture_compression/for_desktop=true
vram_texture_compression/for_mobile=true
html/canvas_resize_policy=2
html/focus_canvas_on_start=true
html/experimental_virtual_keyboard=false
html/head_include="<style>${loading_css}</style><script>${recovery_js}</script>"
progressive_web_app/enabled=false
PRESET

"$GODOT" --headless --path "$project_dir" --export-release "Web" "$output_dir/index.html"

test -s "$output_dir/index.html"
test -s "$output_dir/index.wasm"
test -s "$output_dir/index.pck"
