#!/usr/bin/env bash
set -Eeuo pipefail
cd -- "$(dirname -- "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
run() { bash redsentinel.sh "$@"; }
expect() {
  local expected=$1 status=0
  shift
  run "$@" || status=$?
  if ((status != expected)); then
    printf 'Expected %s, got %s for %s\n' "$expected" "$status" "$*" >&2
    exit 1
  fi
}
tree="$tmp/tree with spaces"
out="$tree/out"
mkdir -p "$out"
printf '  EXAMPLE.test # note\r\nexample.test\n10.0.0.0/32\nfoo bar\n256.1.1.1\n1.2.3.4/33\nfoo-.test\nexample.test/2\nlocalhost' > "$tmp/input"
expect 1 scope --file "$tmp/input" --output "$out"
printf '10.0.0.0/32\nexample.test\nlocalhost\n' | cmp - "$out/scope-validated.txt"
grep -q 'invalid entries: 5; duplicates removed: 1' "$out/scope-report.md"
expect 2 scope --file "$out/scope-validated.txt" --output "$out"
printf 'bad\0name' > "$tmp/input"
expect 2 scope --file "$tmp/input" --output "$out"
expect 2 report --input "$out" --output "$out/scope-report.md"
expect 2 report --input "$tmp"
ln -s "$tmp/input" "$out/http-headers.md"
expect 2 report --input "$out"
rm -- "$out/http-headers.md"
secret=$'customer|\x60\n\t.key'
printf 'never-disclose' > "$tree/$secret"
chmod 606 "$tree/$secret"
expect 1 audit --path "$tree" --output "$out" --redact --fail-on-findings
python3 - "$out/local-audit.json" <<'PY'
import json, sys
with open(sys.argv[1]) as stream:
    result = json.load(stream)
assert result == dict(version="1.4.0", files=1, findings=2,
                      sensitive_names=1, world_writable=1, redacted=True)
PY
run report --input "$out"
if grep -ER 'never-disclose|customer' "$out"; then exit 1; fi
[[ $(stat -c %a "$out/summary.md") == 600 ]]
run audit --path "$tree" --output "$out"
grep -Fq 'customer%7C%60' "$out/local-audit.md"
ln -s "$tmp/input" "$tmp/local-audit.md"
expect 2 audit --path "$tree" --output "$tmp"
printf 'bad\0name' | cmp - "$tmp/input"
mkdir "$tmp/bin"
printf '#!/bin/sh\nexit 1\n' > "$tmp/bin/find"
chmod +x "$tmp/bin/find"
cp "$out/local-audit.md" "$tmp/before"
PATH="$tmp/bin:$PATH" expect 2 audit --path "$tree" --output "$out"
cmp "$tmp/before" "$out/local-audit.md"
manifest="$tmp/reference"
run integrity "$tree" "$manifest"
run verify "$tree" "$manifest"
touch "$tree/new"
expect 1 verify "$tree" "$manifest"
rm "$tree/new"
printf changed > "$tree/$secret"
expect 1 verify "$tree" "$manifest"
rm "$tree/$secret"
expect 1 verify "$tree" "$manifest"
expect 2 verify "$tree" "$tree/missing"
mkdir "$tmp/empty"
run integrity "$tmp/empty" "$tmp/empty.sha256"
run verify "$tmp/empty" "$tmp/empty.sha256"
[[ -z $(find "$tmp" -name '.redsentinel.*' -print -quit) ]]
printf 'Regression tests passed\n'

base="$tmp/"$'-[a]*?\\path\t'
odd="$base"$'\n\n'
dest="$odd/"$'out[*]\n'
mkdir -p "$base" "$odd" "$dest"
touch "$odd/.env"
run audit --path "$odd" --output "$dest"
grep -q 'Sensitive filename' "$dest/local-audit.md"
[[ ! -e "$odd/out[*]" ]]
run report --input "$dest"
cp "$dest/summary.md" "$tmp/saved"
ln -s "$tmp/input" "$dest/http-headers.md"
expect 2 report --input "$dest"
cmp "$tmp/saved" "$dest/summary.md"
[[ ! -e "$odd/out[*]" ]]
run integrity "$odd" "$base/reference"
grep -Fq './.env' "$base/reference"
run verify "$odd" "$base/reference"
expect 2 integrity "$odd" "$odd/inside"
printf 'Literal path tests passed\n'
