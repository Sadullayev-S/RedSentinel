#!/usr/bin/env bash
audit_main() {
  local path='' output='./redsentinel-output' n=0 found=0 mode rel display
  local redact=false strict=false sensitive=0 writable=0 record
  while (($#)); do
    case "$1" in
      --path) [[ -n "${2:-}" ]] || parse_flag "$1"; path="$2"; shift 2 ;;
      --output) [[ -n "${2:-}" ]] || parse_flag "$1"; output="$2"; shift 2 ;;
      --redact) redact=true; shift ;;
      --fail-on-findings) strict=true; shift ;;
      *) parse_flag "$1" ;;
    esac
  done
  [[ -d "$path" ]] || die 'use --path with existing directory'
  IFS= read -r -d '' path < <(realpath -ez -- "$path") || die 'invalid audit directory'
  IFS= read -r -d '' output < <(realpath -mz -- "$output") || die 'invalid output directory'
  [[ "$path" != "$output" ]] || die 'choose a separate output directory'
  check_output "$output/local-audit.md"
  check_output "$output/local-audit.json"
  start_work "$output"
  # Avoid -path patterns so glob characters in directory names remain literal.
  find "$path" -xdev -type d -samefile "$output" -prune -o -type f -printf '%P\t%m\0' |
    LC_ALL=C sort -z > "$RS_WORK/files" || die 'incomplete audit'
  {
    printf '# Local configuration hygiene audit\n\nGenerated: %s\n\n' "$(stamp)"
    printf 'Only filenames and permissions inspected. File contents were not read.\n\n'
    printf '| Finding | File |\n|---|---|\n'
    while IFS= read -r -d '' record; do
      rel=${record%$'\t'*}
      mode=${record##*$'\t'}
      ((n+=1))
      display="file-$n"
      if ! "$redact"; then display=$(md_escape "$rel"); fi
      case "${rel##*/}" in
        .env|.env.*|id_rsa|id_ed25519|*.pem|*.key|credentials.json)
          printf '| Sensitive filename | `%s` |\n' "$display"
          ((sensitive+=1)) ;;
      esac
      if (( (8#$mode & 2) != 0 )); then
        printf '| World-writable file | `%s` |\n' "$display"
        ((writable+=1))
      fi
    done < "$RS_WORK/files"
    found=$((sensitive+writable))
    printf '\nFiles inspected: %s; findings: %s.\n' "$n" "$found"
  } > "$RS_WORK/report"
  printf '{"version":"%s","files":%d,"findings":%d,"sensitive_names":%d,"world_writable":%d,"redacted":%s}\n' \
    "$VERSION" "$n" "$found" "$sensitive" "$writable" "$redact" > "$RS_WORK/json"
  publish "$RS_WORK/json" "$output/local-audit.json"
  publish "$RS_WORK/report" "$output/local-audit.md"
  info "Local audit: $output/local-audit.md"
  if "$strict" && ((found)); then return 1; fi
}
