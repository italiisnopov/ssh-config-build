# shellcheck shell=bash

fragment_error() {
  printf 'fragment error: %s\n' "$*" >&2
}

fragment_files() {
  local dir=$1
  find "$dir" -maxdepth 1 -type f -name '*.conf' -print | LC_ALL=C sort
}

fragment_basename() {
  basename -- "$1"
}

fragment_has_order_prefix() {
  local name=$1
  case "$name" in
    [0-9][0-9]-*|[0-9][0-9][0-9]-*) return 0 ;;
    *) return 1 ;;
  esac
}

fragment_first_directive() {
  awk '
    /^[[:space:]]*$/ { next }
    /^[[:space:]]*#/ { next }
    { sub(/^[[:space:]]+/, ""); print; exit }
  ' "$1"
}

fragment_validate() {
  local file=$1 name first
  name=$(fragment_basename "$file")
  if ! fragment_has_order_prefix "$name"; then
    fragment_error "$name must start with a numeric prefix such as 10-"
    return 1
  fi
  first=$(fragment_first_directive "$file")
  case "$first" in
    Host[[:space:]]*|Match[[:space:]]*|Include[[:space:]]*) return 0 ;;
    '') fragment_error "$name is empty"; return 1 ;;
    *) fragment_error "$name must start with Host, Match, or Include"; return 1 ;;
  esac
}
