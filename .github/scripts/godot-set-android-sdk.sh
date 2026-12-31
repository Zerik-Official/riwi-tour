#!/usr/bin/env bash
# Tells the Godot of a CI runner where its Java and Android SDK are. Godot reads them from the settings of the editor,
# so this must not run on the computer of a developer.
set -euo pipefail

: "${CI:?This script only runs on a CI runner}"
: "${GODOT:?GODOT must point to the Godot executable}"
: "${JAVA_HOME:?JAVA_HOME must point to a JDK}"
: "${ANDROID_HOME:?ANDROID_HOME must point to the Android SDK}"

version="$("$GODOT" --version | cut -d. -f1,2)"
settings_dir="${XDG_CONFIG_HOME:-$HOME/.config}/godot"
settings_file="$settings_dir/editor_settings-$version.tres"

mkdir -p "$settings_dir"
if [ ! -f "$settings_file" ]; then
  printf '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n' > "$settings_file"
fi
sed -i -e '/^export\/android\/java_sdk_path/d' -e '/^export\/android\/android_sdk_path/d' "$settings_file"
{
  echo "export/android/java_sdk_path = \"$JAVA_HOME\""
  echo "export/android/android_sdk_path = \"$ANDROID_HOME\""
} >> "$settings_file"
