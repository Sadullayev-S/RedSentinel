#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'
umask 077
VERSION=1.3.0
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/lib/common.sh"
usage() {
cat <<'HELP'
RedSentinel — authorized pentest readiness & evidence toolkit
Usage:
  ./redsentinel.sh doctor [--json]
  ./redsentinel.sh scope --file targets.txt [--output DIR]
  ./redsentinel.sh audit --path DIR [--redact] [--fail-on-findings] [--output DIR]
  ./redsentinel.sh headers --url http://localhost:8080 [--output DIR]
  ./redsentinel.sh report --input DIR [--output FILE]
  ./redsentinel.sh integrity DIRECTORY MANIFEST
  ./redsentinel.sh verify DIRECTORY MANIFEST
  ./redsentinel.sh dashboard AUDIT.json --output FILE.html [--before BEFORE.json] [--lang en|uz]
  ./redsentinel.sh compare BEFORE.json AFTER.json [--json] [--fail-on-increase]
  ./redsentinel.sh keygen KEY
  ./redsentinel.sh seal FILE KEY TAG
  ./redsentinel.sh verify-seal FILE KEY TAG
  ./redsentinel.sh --help
Features: local tool readiness, scope validation, local secrets/configuration hygiene,
read-only HTTP security-header inspection, deterministic Markdown reports.
No exploitation, brute force, stealth, credential harvesting or automated attack chains.
HELP
}
main() {
  local cmd="${1:---help}"; shift || :
  if [[ -v SOURCE_DATE_EPOCH ]]; then
    [[ "$SOURCE_DATE_EPOCH" =~ ^[0-9]{1,12}$ ]] && stamp >/dev/null || die 'invalid SOURCE_DATE_EPOCH'
  fi
  case "$cmd" in
    dashboard|compare|keygen|seal|verify-seal) require_cmd python3; python3 -I "$ROOT/lib/evidence.py" "$cmd" "$@" ;;
    integrity) source "$ROOT/lib/integrity.sh"; integrity_main "$@" ;;
    verify) source "$ROOT/lib/integrity.sh"; verify_main "$@" ;;
    doctor) source "$ROOT/lib/doctor.sh"; doctor_main "$@" ;;
    scope) source "$ROOT/lib/scope.sh"; scope_main "$@" ;;
    audit) source "$ROOT/lib/audit.sh"; audit_main "$@" ;;
    headers) source "$ROOT/lib/headers.sh"; headers_main "$@" ;;
    report) source "$ROOT/lib/report.sh"; report_main "$@" ;;
    -h|--help|help) usage ;;
    -v|--version) echo "$VERSION" ;;
    *) die "unknown command: $cmd" ;;
  esac
}
main "$@"
