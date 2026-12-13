#!/usr/bin/env bash
valid_scope() {
  local host=${1%/*} part prefix
  local -a parts
  [[ -n "$host" && "$host" != .* && "$host" != *. && "$host" != *..* && ${#host} -le 253 ]] || return 1
  IFS=. read -r -a parts <<< "$host"
  if [[ "$host" =~ ^[0-9.]+$ ]]; then
    [[ ${#parts[@]} -eq 4 ]] || return 1
    for part in "${parts[@]}"; do
      [[ "$part" =~ ^(0|[1-9][0-9]{0,2})$ ]] && ((part <= 255)) || return 1
    done
    if [[ "$1" == */* ]]; then
      prefix=${1##*/}
      [[ "$prefix" =~ ^(0|[1-9][0-9]?)$ ]] && ((prefix <= 32)) || return 1
    fi
  else
    [[ "$host" == "$1" ]] || return 1
    for part in "${parts[@]}"; do
      [[ "$part" =~ ^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$ ]] || return 1
    done
  fi
}

scope_main() {
  local LC_ALL=C file='' output='./redsentinel-output' line count=0 invalid=0 number=0 unique
  while (($#)); do
    case "$1" in
      --file) [[ -n "${2:-}" ]] || parse_flag "$1"; file="$2"; shift 2 ;;
      --output) [[ -n "${2:-}" ]] || parse_flag "$1"; output="$2"; shift 2 ;;
      *) parse_flag "$1" ;;
    esac
  done
  [[ -f "$file" ]] || die 'use --file with existing scope file'
  check_output "$output/scope-validated.txt"
  check_output "$output/scope-report.md"
  start_work "$output"
  for line in scope-validated.txt scope-report.md; do
    [[ ! "$file" -ef "$output/$line" ]] || die 'output would overwrite input'
  done
  cat -- "$file" > "$RS_WORK/input" || die 'cannot read scope'
  if IFS= read -r -d '' line < "$RS_WORK/input"; then die 'binary scope file'; fi
  while IFS= read -r line || [[ -n "$line" ]]; do
    ((number+=1))
    line=${line%%#*}
    line=${line#"${line%%[![:space:]]*}"}
    line=${line%"${line##*[![:space:]]}"}
    [[ -n "$line" ]] || continue
    line=${line,,}
    if valid_scope "$line"; then
      printf '%s\n' "$line"
      ((count+=1))
    else
      warn "invalid scope item at line $number"
      ((invalid+=1))
    fi
  done < "$RS_WORK/input" > "$RS_WORK/accepted"
  LC_ALL=C sort -u "$RS_WORK/accepted" > "$RS_WORK/list"
  unique=$(wc -l < "$RS_WORK/list")
  {
    printf '# Scope validation\n\nGenerated: %s\n\n' "$(stamp)"
    printf 'Valid entries: %d; invalid entries: %d; duplicates removed: %d.\n\n' "$unique" "$invalid" "$((count-unique))"
    printf 'Confirm ownership and authorization separately.\n'
  } > "$RS_WORK/report"
  publish "$RS_WORK/list" "$output/scope-validated.txt"
  publish "$RS_WORK/report" "$output/scope-report.md"
  info "Scope output: $output/scope-validated.txt"
  ((invalid == 0 && unique > 0))
}
