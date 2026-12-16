#!/bin/sh
set -eu
root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
nutria=${NUTRIA:-nutria}
cd "$root"
"$nutria" --check main.nutria
"$nutria" test main.nutria
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
for src in main.nutria parser_test.nutria krate/krate.nutria examples/summarize/main.nutria; do
    "$nutria" fmt "$src" > "$tmp/formatted"
    diff -u "$src" "$tmp/formatted"
done
test "$("$nutria" main.nutria scan a.yml --format json b.yml -l -2)" = '{"files":["a.yml","b.yml"],"limit":-2,"verbose":false}'
test "$("$nutria" main.nutria explain RULE-1)" = 'Rule: RULE-1'
test "$("$nutria" main.nutria scan -- --help)" = 'Scan plan: --help'
test "$("$nutria" main.nutria scan --help | head -n 1)" = 'Usage: audit scan [flags] FILE...'
test "$("$nutria" main.nutria --help | head -n 1)" = 'Usage: audit <command> [args]'
if "$nutria" main.nutria scan --help --limti 3 > "$tmp/out" 2>"$tmp/err"; then
    echo 'unexpected successful dispatch' >&2
    exit 1
fi
test ! -s "$tmp/out"
grep -F 'unknown_flag: unknown flag: --limti' "$tmp/err" >/dev/null
cp -R krate "$tmp/krate"
cp examples/summarize/main.nutria "$tmp/main.nutria"
"$nutria" --check "$tmp/main.nutria"
test "$("$nutria" "$tmp/main.nutria" --limit=2 notes.txt)" = 'Summarize: notes.txt limit: 2'
test "$("$nutria" "$tmp/main.nutria")" = 'Use stdin; limit: 10'
printf '%s\n' 'CLI and formatting checks passed.'
