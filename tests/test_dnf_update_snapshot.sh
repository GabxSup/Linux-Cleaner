#!/bin/bash
set -uo pipefail

script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
script="$script_dir/cleaner.sh"

capture_updates_definition=$(sed -n '/^capture_updates_dnf() {/,/^}/p' "$script")
task_dnf_definition=$(sed -n '/^task_dnf() {/,/^}/p' "$script")
if [[ -z "$capture_updates_definition" || -z "$task_dnf_definition" ]]; then
    echo "Could not load DNF functions from cleaner.sh" >&2
    exit 1
fi
eval "$capture_updates_definition"
eval "$task_dnf_definition"

UPDATES_LIST_FILE=$(mktemp)
trap 'rm -f "$UPDATES_LIST_FILE"' EXIT
UPDATES_AVAILABLE=false
metadata_refreshed=false

log() { :; }

dnf() {
    if [[ "$metadata_refreshed" != true ]]; then
        return 1
    fi
    printf '%s\n' 'example-package.x86_64 1.2-3 repo'
    return 100
}

run_task() {
    if [[ "$1" == "Refreshing DNF metadata" ]]; then
        metadata_refreshed=true
    fi
}

task_dnf

if [[ "$UPDATES_AVAILABLE" != true ]] || ! grep -Fxq 'example-package.x86_64 1.2-3 repo' "$UPDATES_LIST_FILE"; then
    echo "DNF updates were not captured after metadata refresh" >&2
    exit 1
fi
