#!/usr/bin/env bash
# Writes the Android export preset (export_presets.cfg is git-ignored) and exports a signed APK for 64-bit phones.
# Android only installs an update over the game when it has the same signature and a higher version code, which comes
# from the version of the project: 1.2.3 is 10203. Godot reads the keystore from the GODOT_ANDROID_KEYSTORE variables.
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

: "${GODOT:?GODOT must point to the Godot executable}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PATH:?the path of the keystore is missing}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_USER:?the alias of the key is missing}"
: "${GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD:?the password of the keystore is missing}"
project_dir="${1:?usage: godot-export-android.sh <project_dir> <output_dir>}"
output_dir="${2:?usage: godot-export-android.sh <project_dir> <output_dir>}"

mkdir -p "$output_dir"
output_dir="$(cd "$output_dir" && pwd)"
source "$script_dir/godot-export-filter.sh"

version="$(sed -nE 's/^config\/version="([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' "$project_dir/project.godot")"
IFS=. read -r major minor patch <<< "${version:?the project has no version like 1.2.3}"
version_code=$((major * 10000 + minor * 100 + patch))

cat > "$project_dir/export_presets.cfg" <<PRESET
[preset.0]

name="Android"
platform="Android"
runnable=true
custom_features="installed"
export_filter="all_resources"
include_filter=""
exclude_filter="${export_exclude_filter}"
export_path=""

[preset.0.options]

gradle_build/use_gradle_build=false
architectures/armeabi-v7a=false
architectures/arm64-v8a=true
architectures/x86=false
architectures/x86_64=false
version/code=$version_code
version/name="$version"
package/unique_name="com.zerikofficial.riwitour"
package/name="RIWI Tour"
package/signed=true
screen/immersive_mode=true
permissions/internet=true
permissions/vibrate=true
PRESET

"$GODOT" --headless --path "$project_dir" --export-release "Android" "$output_dir/riwi-tour-android.apk"

test -s "$output_dir/riwi-tour-android.apk"
