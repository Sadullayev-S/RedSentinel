#!/usr/bin/env bash
snapshot() {
  local root manifest parent
  IFS= read -r -d '' root < <(realpath -ez -- "$1") || die 'invalid directory'
  [[ -d "$root" && "$root" != / ]] || die 'select a directory below /'
  [[ ! -L "$2" ]] || die 'manifest cannot be a symlink'
  IFS= read -r -d '' parent < <(dirname -z -- "$2") || die 'invalid manifest path'
  IFS= read -r -d '' parent < <(realpath -ez -- "$parent") || die 'invalid manifest directory'
  IFS= read -r -d '' manifest < <(realpath -mz -- "$2") || die 'invalid manifest'
  [[ "$manifest" != "$root" && "$manifest" != "$root/"* ]] || die 'manifest must be outside inspected directory'
  start_work "$parent"
  # NUL-separated names support whitespace, backslashes and embedded newlines.
  (cd -- "$root" && find . -xdev -type f -print0 |
    LC_ALL=C sort -z -T "$RS_WORK" | xargs -0 -r sha256sum --) > "$RS_WORK/snapshot" ||
    die 'integrity collection failed'
}

integrity_main() {
  [[ $# -eq 2 ]] || die 'usage: integrity DIRECTORY MANIFEST'
  [[ ! -e "$2" ]] || die 'manifest already exists'
  snapshot "$1" "$2"
  ln -T -- "$RS_WORK/snapshot" "$2" || die 'cannot create manifest'
  info 'Manifest created. Store separately in a trusted location.'
}

verify_main() {
  [[ $# -eq 2 ]] || die 'usage: verify DIRECTORY MANIFEST'
  [[ -f "$2" ]] || die 'missing manifest'
  snapshot "$1" "$2"
  # Treat the supplied manifest as data. Never open paths named in it.
  local status=0
  cmp -s -- "$RS_WORK/snapshot" "$2" || status=$?
  case "$status" in
    0) info 'Integrity verified' ;;
    1) warn 'Integrity mismatch. Files or manifest changed.'; return 1 ;;
    *) die 'manifest comparison failed' ;;
  esac
}
