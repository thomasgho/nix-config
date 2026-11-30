#!/usr/bin/env bash
set -euo pipefail

greet() {
    local name="${1:-world}"
    printf 'hello %s\n' "$name"
}

for f in *.txt; do
    [ -f "$f" ] && greet "$f"
done
