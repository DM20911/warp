#!/bin/sh
# Simple macOS Keychain wrapper for AI provider credentials.
# Service prefix: warp-by-dm20911

KC_SERVICE_PREFIX="warp-by-dm20911"

kc_set() {
  # $1 = provider, $2 = key name, $3 = value
  security add-generic-password \
    -a "$USER" \
    -s "${KC_SERVICE_PREFIX}:$1:$2" \
    -w "$3" -U >/dev/null 2>&1
}

kc_get() {
  # $1 = provider, $2 = key name
  security find-generic-password \
    -a "$USER" \
    -s "${KC_SERVICE_PREFIX}:$1:$2" \
    -w 2>/dev/null
}

kc_has() {
  kc_get "$1" "$2" >/dev/null 2>&1
}

kc_del() {
  security delete-generic-password \
    -a "$USER" \
    -s "${KC_SERVICE_PREFIX}:$1:$2" >/dev/null 2>&1
}
