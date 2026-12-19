#!/bin/bash
set -uo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
script="$script_dir/cleaner.sh"

cleanup_definition=$(sed -n '/^clean_user_artifacts() {/,/^}/p' "$script")
if [[ -z "$cleanup_definition" ]]; then
    echo "Could not load clean_user_artifacts from cleaner.sh" >&2
    exit 1
fi
eval "$cleanup_definition"

log() { :; }

tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT

home="$tmp_dir/home"
mkdir -p "$home/.cache" "$home/.local/share"
mkdir -p "$tmp_dir/thumbnails-target" "$tmp_dir/trash-target"
printf 'keep\n' > "$tmp_dir/thumbnails-target/important"
printf 'keep\n' > "$tmp_dir/trash-target/important"
ln -s "$tmp_dir/thumbnails-target" "$home/.cache/thumbnails"
ln -s "$tmp_dir/trash-target" "$home/.local/share/Trash"

clean_user_artifacts "$home"

if [[ ! -f "$tmp_dir/thumbnails-target/important" || ! -f "$tmp_dir/trash-target/important" ]]; then
    echo "Cleanup followed a symlink outside the user's cache or trash directory" >&2
    exit 1
fi

rm "$home/.cache/thumbnails" "$home/.local/share/Trash"
mkdir -p "$tmp_dir/cache-parent/thumbnails" "$tmp_dir/local-parent" "$tmp_dir/share-target/Trash"
printf 'keep\n' > "$tmp_dir/cache-parent/thumbnails/important"
printf 'keep\n' > "$tmp_dir/share-target/Trash/important"
rm -rf "$home/.cache" "$home/.local"
ln -s "$tmp_dir/cache-parent" "$home/.cache"
mkdir -p "$home/.local"
ln -s "$tmp_dir/share-target" "$home/.local/share"

clean_user_artifacts "$home"

if [[ ! -f "$tmp_dir/cache-parent/thumbnails/important" || ! -f "$tmp_dir/share-target/Trash/important" ]]; then
    echo "Cleanup followed a symlink in a parent of the user's cache or trash directory" >&2
    exit 1
fi

rm "$home/.cache" "$home/.local/share"
mkdir -p "$home/.cache/thumbnails" "$home/.local/share/Trash"
printf 'remove\n' > "$home/.cache/thumbnails/old"
printf 'remove\n' > "$home/.local/share/Trash/old"

clean_user_artifacts "$home"

if [[ -e "$home/.cache/thumbnails/old" || -e "$home/.local/share/Trash/old" ]]; then
    echo "Cleanup did not remove files from real cache and trash directories" >&2
    exit 1
fi
