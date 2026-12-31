#!/usr/bin/env bash
# Removes the references to the godot_ai editor addon (plugin entry and game helper autoload)
# so CI never starts its MCP server and the project imports and exports cleanly, then runs
# the first import. The import of Godot sometimes hangs on a file at random, so it gets a time
# limit and is started again, which continues with the files that were not imported yet.
set -euo pipefail

: "${GODOT:?GODOT must point to the Godot executable}"
project_dir="${1:?usage: godot-prepare-project.sh <project_dir>}"
project_file="$project_dir/project.godot"

sed -i \
  -e '/^_mcp_game_helper=/d' \
  -e 's#"res://addons/godot_ai/plugin.cfg", ##' \
  "$project_file"

import_time_limit=180
import_attempts=3
for attempt in $(seq "$import_attempts"); do
  status=0
  timeout --kill-after=10 "$import_time_limit" "$GODOT" --headless --path "$project_dir" --import || status=$?
  if [ "$status" -ne 124 ] && [ "$status" -ne 137 ]; then
    exit "$status"
  fi
  echo "::warning::The import did not finish in $import_time_limit s (attempt $attempt of $import_attempts)."
done
echo "::error::The import of the project hung $import_attempts times."
exit 1
