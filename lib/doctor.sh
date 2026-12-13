#!/usr/bin/env bash
doctor_main() {
  local json=0 x installed status=0
  [[ $# -eq 0 ]] || { [[ $# -eq 1 && "$1" == '--json' ]] && json=1 || parse_flag "${1:-}"; }
  local -a names=(bash curl git openssl python3 jq shellcheck)
  (( json )) && printf '{"version":"%s","tools":[' "$VERSION"
  local sep=''
  for x in "${names[@]}"; do
    if command -v "$x" >/dev/null 2>&1; then installed=true; else installed=false; [[ "$x" == 'bash' || "$x" == 'curl' ]] && status=1; fi
    if (( json )); then printf '%s{"name":"%s","installed":%s}' "$sep" "$x" "$installed"; sep=','
    else printf '%-12s %s\n' "$x" "$installed"; fi
  done
  (( json )) && printf '],"required_tools_present":%s}\n' "$([[ $status -eq 0 ]] && echo true || echo false)"
  return "$status"
}
