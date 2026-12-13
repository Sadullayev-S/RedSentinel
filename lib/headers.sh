#!/usr/bin/env bash
headers_main() {
  local url='' output='' host='' status='' key value
  while (($#)); do
    case "$1" in
      --url|--output) (($# >= 2)) || parse_flag "$1"; case "$1" in --url) url="$2";; --output) output="$2";; esac; shift 2;;
      *) parse_flag "$1";;
    esac
  done
  [[ "$url" =~ ^https?://[a-zA-Z0-9.-]+(:[0-9]{1,5})?(/[^[:space:]]*)?$ ]] || die 'URL must be http(s), hostname, optional port/path; no userinfo or special characters'
  # Restrict by default to locally controlled test environments to prevent surprise third-party traffic.
  host="${url#*://}"; host="${host%%/*}"; host="${host%%:*}"
  case "$host" in localhost|127.0.0.1) ;; *) die 'Only localhost or 127.0.0.1 accepted' ;; esac
  require_cmd curl
  [[ -n "$output" ]] || output='./redsentinel-output'
  start_work "$output"
  local origin="${url#*://}"
  origin="${origin%%/*}"
  local raw="$RS_WORK/raw"
  # Do not follow redirects or accept proxies; timeouts, fixed maximum received bytes.
  if ! curl -q --globoff --silent --proto "=http,https" --resolve "localhost:80:127.0.0.1" --resolve "localhost:443:127.0.0.1" --show-error --noproxy '*' --max-time 8 --connect-timeout 3 --max-filesize 65536 --head --output "$raw" -- "$url"; then die 'HTTP inspection failed'; fi
  local report="$output/http-headers.md"
  {
    printf '# HTTP header review\n\nTarget: `%s`\n\n' "${url%%://*}://${origin}"
    printf 'Read-only HEAD request, no redirects. Header presence is not proof of security.\n\n'
    printf '| Header | Observed |\n|---|---|\n'
    for key in strict-transport-security content-security-policy x-content-type-options referrer-policy permissions-policy; do
      value="$(grep -i -m1 "^${key}:" "$raw" | cut -d: -f2- | tr -d '\r' || true)"
      [[ -n "$value" ]] && status='Present' || status='Absent'
      printf '| `%s` | %s |\n' "$key" "$status"
    done
    printf '\nReview deployment context before interpreting absences (for example, HSTS is HTTPS-only).\n'
  } > "$RS_WORK/report"
  publish "$RS_WORK/report" "$report"
  info "HTTP report: $report"
}
