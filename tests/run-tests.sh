#!/usr/bin/env bash
set -euo pipefail

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
BIN="$ROOT/bin/ssh-config-build"
TMP=$(mktemp -d "${TMPDIR:-/tmp}/ssh-config-test.XXXXXX")
trap 'rm -rf -- "$TMP"' EXIT

pass=0

fail() {
  printf 'not ok: %s\n' "$*" >&2
  exit 1
}

ok() {
  pass=$((pass + 1))
  printf 'ok %d - %s\n' "$pass" "$*"
}

write_frag() {
  local dir=$1 name=$2 body=$3
  mkdir -p -- "$dir"
  printf '%s\n' "$body" > "$dir/$name"
}

test_orders_fragments() {
  local dir="$TMP/order" out="$TMP/order.conf" base work
  write_frag "$dir" "20-work.conf" $'Host work\n    User deploy'
  write_frag "$dir" "10-base.conf" $'Host *\n    ServerAliveInterval 30'
  "$BIN" -f "$dir" -o "$out" >/dev/null 2>&1
  base=$(grep -n '^Host \*' "$out" | cut -d: -f1 || true)
  work=$(grep -n '^Host work' "$out" | cut -d: -f1 || true)
  [ -n "$base" ] || fail 'base host missing'
  [ -n "$work" ] || fail 'work host missing'
  [ "$base" -lt "$work" ] || fail 'fragments were not sorted'
  ok 'sorts fragments by filename'
}

test_rejects_unordered_name() {
  local dir="$TMP/badname" out="$TMP/badname.conf"
  write_frag "$dir" "work.conf" 'Host work'
  if "$BIN" -f "$dir" -o "$out" >/dev/null 2>&1; then
    fail 'unordered fragment accepted'
  fi
  ok 'rejects fragments without numeric prefix'
}

test_rejects_bad_directive() {
  local dir="$TMP/baddirective" out="$TMP/baddirective.conf"
  write_frag "$dir" "10-bad.conf" 'Port 22'
  if "$BIN" -f "$dir" -o "$out" >/dev/null 2>&1; then
    fail 'fragment without Host or Match accepted'
  fi
  ok 'rejects fragments without a block directive'
}

test_check_mode() {
  local dir="$TMP/check" out="$TMP/check.conf"
  write_frag "$dir" "10-base.conf" 'Host *'
  "$BIN" -f "$dir" -o "$out" >/dev/null 2>&1
  "$BIN" -f "$dir" -o "$out" --check >/dev/null 2>&1
  write_frag "$dir" "10-base.conf" $'Host *\n    Port 22'
  if "$BIN" -f "$dir" -o "$out" --check >/dev/null 2>&1; then
    fail 'drift not detected'
  fi
  ok 'check mode detects drift'
}

test_no_header() {
  local dir="$TMP/noheader" out="$TMP/noheader.conf" first
  write_frag "$dir" "10-base.conf" 'Host *'
  "$BIN" -f "$dir" -o "$out" --no-header >/dev/null 2>&1
  first=$(head -n 1 "$out")
  [ "$first" = "Host *" ] || fail "unexpected first line: $first"
  ok 'omits generated header'
}

test_stdout() {
  local dir="$TMP/stdout" out
  write_frag "$dir" "10-base.conf" 'Host *'
  out=$("$BIN" -f "$dir" --stdout --no-header)
  case "$out" in
    *"Host *"*) ok 'writes composed config to stdout' ;;
    *) fail 'stdout output missing host block' ;;
  esac
}

test_missing_dir() {
  if "$BIN" -f "$TMP/does-not-exist" --stdout >/dev/null 2>&1; then
    fail 'missing directory accepted'
  fi
  ok 'rejects missing fragment directory'
}

test_orders_fragments
test_rejects_unordered_name
test_rejects_bad_directive
test_check_mode
test_no_header
test_stdout
test_missing_dir

printf '1..%d\n' "$pass"
