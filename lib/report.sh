#!/usr/bin/env bash
report_main() {
  local input='' output='' file
  while (($#)); do
    case "$1" in
      --input|--output) (($# >= 2)) || parse_flag "$1"; case "$1" in --input) input="$2";; --output) output="$2";; esac; shift 2;;
      *) parse_flag "$1";;
    esac
  done
  [[ -n "$input" && -d "$input" ]] || die 'use --input with existing directory'
  [[ -n "$output" ]] || output="${input%/}/summary.md"
  [[ ! -L "$output" ]] || die "output cannot be a symlink"
  for file in local-audit.json scope-validated.txt; do
    [[ ! "$input/$file" -ef "$output" ]] || die 'output overlaps evidence'
  done
  local count=0 parent
  IFS= read -r -d '' parent < <(dirname -z -- "$output") || die 'invalid output path'
  start_work "$parent"
  { printf '# RedSentinel engagement report\n\nGenerated: %s\n\n' "$(stamp)"; printf 'Authorization, dates and rules of engagement must be documented separately.\n\n';
    for file in scope-report.md local-audit.md http-headers.md; do
      [[ ! -L "$input/$file" ]] || die 'symlink evidence rejected'
      [[ ! "$input/$file" -ef "$output" ]] || die 'output overlaps evidence'
      if [[ -f "$input/$file" ]]; then
        ((count+=1))
        printf '\n---\n\n'; cat -- "$input/$file"; printf '\n'
      fi
    done
  } > "$RS_WORK/report"
  ((count)) || die 'no evidence found'
  publish "$RS_WORK/report" "$output"
  info "Combined report: $output"
}
