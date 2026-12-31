#!/usr/bin/env bash
# Writes the Windows and Linux export presets (export_presets.cfg is git-ignored) and exports a release build of each,
# as one file that carries the game package. GameUpdater looks for these file names in the releases of the repository.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

: "${GODOT:?GODOT must point to the Godot executable}"
project_dir="${1:?usage: godot-export-desktop.sh <project_dir> <output_dir>}"
output_dir="${2:?usage: godot-export-desktop.sh <project_dir> <output_dir>}"

mkdir -p "$output_dir"
output_dir="$(cd "$output_dir" && pwd)"
source "$script_dir/godot-export-filter.sh"

write_preset() {
  local index="$1" name="$2" platform="$3"
  cat <<PRESET
[preset.$index]

name="$name"
platform="$platform"
runnable=true
custom_features="installed"
export_filter="all_resources"
include_filter=""
exclude_filter="${export_exclude_filter}"
export_path=""

[preset.$index.options]

binary_format/embed_pck=true
binary_format/architecture="x86_64"
texture_format/s3tc_bptc=true
texture_format/etc2_astc=false

PRESET
}

{
  write_preset 0 "Windows" "Windows Desktop"
  write_preset 1 "Linux" "Linux"
} > "$project_dir/export_presets.cfg"

"$GODOT" --headless --path "$project_dir" --export-release "Windows" "$output_dir/riwi-tour-windows-x86_64.exe"
"$GODOT" --headless --path "$project_dir" --export-release "Linux" "$output_dir/riwi-tour-linux-x86_64"

test -s "$output_dir/riwi-tour-windows-x86_64.exe"
test -s "$output_dir/riwi-tour-linux-x86_64"
