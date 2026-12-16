#!/bin/sh
# Run an example with the local package vendored beside its entry point.
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
case "${1:-}" in
    summarize) example=$1; shift ;;
    *) echo 'usage: scripts/example.sh summarize [args...]' >&2; exit 2 ;;
esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
cp -R "$root/krate" "$tmp/krate"
cp "$root/examples/$example/main.nutria" "$tmp/main.nutria"
"${NUTRIA:-nutria}" "$tmp/main.nutria" "$@"
