#!/usr/bin/env bash
set -euo pipefail

web_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo_dir="$(git -C "$web_dir" rev-parse --show-toplevel)"
output_dir="$web_dir/public/godot"
team_commit="$(git -C "$repo_dir" merge-base HEAD origin/dev)"

if ! git -C "$repo_dir" diff --quiet -- apps/web/public/godot/index.html ||
   ! git -C "$repo_dir" diff --cached --quiet -- apps/web/public/godot/index.html; then
  echo 'The Godot HTML has local changes. Preserve them before syncing the export.' >&2
  exit 1
fi

temp_dir="$(mktemp -d)"
trap 'rm -rf "$temp_dir"' EXIT
if [ -n "${GODOT_WEB_EXPORT:-}" ]; then
  cp -a "$GODOT_WEB_EXPORT"/. "$temp_dir"/
else
  run_id="$(gh run list --repo Zerik-Official/riwi-tour --workflow godot-web.yml --commit "$team_commit" --status success --limit 1 --json databaseId --jq '.[0].databaseId // empty')"
  if [ -z "$run_id" ]; then
    echo "No successful Godot Web build found for integrated team commit $team_commit." >&2
    exit 1
  fi
  gh run download "$run_id" --repo Zerik-Official/riwi-tour --name "godot-web-$team_commit" --dir "$temp_dir"
fi
for file in index.html index.js index.wasm index.pck; do
  if [ ! -s "$temp_dir/$file" ]; then
    echo "Godot export is missing $file." >&2
    exit 1
  fi
done
mkdir -p "$output_dir"
cp -a "$temp_dir"/. "$output_dir"/
perl -0777 -i -pe 's/\n+\z/\n/' "$output_dir/index.html"
echo "Installed Godot Web export for $team_commit in $output_dir."
