#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf -- "$tmp"' EXIT
bash "$ROOT/redsentinel.sh" --help >/dev/null
bash "$ROOT/redsentinel.sh" doctor --json | grep -q '"tools"'
printf 'localhost\nexample.test\n# comment\n' > "$tmp/scope.txt"
bash "$ROOT/redsentinel.sh" scope --file "$tmp/scope.txt" --output "$tmp/out"
grep -q 'example.test' "$tmp/out/scope-validated.txt"
printf 'secret' > "$tmp/.env"
bash "$ROOT/redsentinel.sh" audit --path "$tmp" --output "$tmp/out"
grep -q 'Sensitive filename' "$tmp/out/local-audit.md"
bash "$ROOT/redsentinel.sh" report --input "$tmp/out" --output "$tmp/combined.md"
grep -q 'Local configuration' "$tmp/combined.md"
if bash "$ROOT/redsentinel.sh" headers --url 'https://example.com' --output "$tmp/out" >/dev/null 2>&1; then echo 'unsafe remote URL accepted' >&2; exit 1; fi
printf 'Smoke tests passed\n'
mkdir "$tmp/sample"
printf 'fixture' > "$tmp/sample/file"
bash "$ROOT/redsentinel.sh" integrity "$tmp/sample" "$tmp/manifest"
(cd "$tmp/sample" && sha256sum -c "$tmp/manifest")
if bash "$ROOT/redsentinel.sh" integrity "$tmp/sample" "$tmp/sample/manifest"; then exit 1; fi
if bash "$ROOT/redsentinel.sh" integrity "$tmp/sample" "$tmp/manifest"; then exit 1; fi
printf 'Integrity regression tests passed\n'
