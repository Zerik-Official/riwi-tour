#!/usr/bin/env bash
# Writes the version of a release into the project settings, so the game can tell whether a newer one exists.
# It takes the tag of the release, for example v0.2.0.
set -euo pipefail

project_dir="${1:?usage: godot-set-version.sh <project_dir> <tag>}"
tag="${2:?usage: godot-set-version.sh <project_dir> <tag>}"

if ! [[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "::error::The tag must look like v1.2.3, not $tag" >&2
  exit 1
fi

sed -i -E "s#^config/version=.*#config/version=\"${tag#v}\"#" "$project_dir/project.godot"
grep -qF "config/version=\"${tag#v}\"" "$project_dir/project.godot"
echo "Version ${tag#v} written to $project_dir/project.godot."
