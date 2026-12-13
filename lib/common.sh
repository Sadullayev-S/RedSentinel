#!/usr/bin/env bash
set -Eeuo pipefail
info() { printf '[+] %s\n' "$*" >&2; }
warn() { printf '[!] %s\n' "$*" >&2; }
die() { printf '[x] %s\n' "$*" >&2; exit 2; }
require_cmd() { command -v "$1" >/dev/null 2>&1 || die "missing dependency: $1"; }
ensure_dir() { mkdir -p -- "$1" || die "cannot create directory: $1"; }
stamp() {
  if [[ -v SOURCE_DATE_EPOCH ]]; then
    date -u -d "@$SOURCE_DATE_EPOCH" +'%Y-%m-%dT%H:%M:%SZ'
  else
    date -u +'%Y-%m-%dT%H:%M:%SZ'
  fi
}
md_escape() {
  local s="$1"
  s=${s//[[:cntrl:]]/ }
  s=${s//\`/%60}
  s=${s//|/%7C}
  printf '%s' "$s"
}
parse_flag() { die "unknown or incomplete argument: ${1:-<empty>}"; }

# Keep partially written files private and publish by rename on the same filesystem.
RS_WORK=''
cleanup() {
  if [[ -n "$RS_WORK" ]]; then rm -rf -- "$RS_WORK"; fi
}
trap cleanup EXIT
start_work() {
  ensure_dir "$1"
  RS_WORK=$(mktemp -d -- "$1/.redsentinel.XXXXXXXX") || die 'cannot stage output'
}
check_output() {
  [[ ! -L "$1" && ( ! -e "$1" || -f "$1" ) ]] || die 'unsafe output destination'
}
publish() {
  check_output "$2"
  mv -fT -- "$1" "$2" || die 'cannot publish output'
}
