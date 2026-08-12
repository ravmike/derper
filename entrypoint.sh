#!/bin/sh
# Compatibility entrypoint for the existing DERP_* environment contract.
set -eu

fail() {
  echo "derper entrypoint: $*" >&2
  exit 64
}

normalize_bool() {
  case "$1" in
    true|TRUE|1) echo true ;;
    false|FALSE|0) echo false ;;
    *) fail "expected true or false, got $1" ;;
  esac
}

valid_port() {
  case "$1" in
    ''|*[!0-9]*) return 1 ;;
  esac
  [ "$1" -ge 1 ] && [ "$1" -le 65535 ]
}

: "${DERP_ADDR:=:443}"
: "${DERP_CERT_DIR:=/var/lib/derper/certs}"
: "${DERP_CERT_MODE:=letsencrypt}"
: "${DERP_DOMAIN:=derp.tailscale.com}"
: "${DERP_HTTP_PORT:=80}"
: "${DERP_STUN:=true}"
: "${DERP_STUN_PORT:=3478}"
: "${DERP_VERIFY_CLIENTS:=false}"
: "${DERP_VERIFY_CLIENT_URL:=}"

[ -n "$DERP_ADDR" ] || fail "DERP_ADDR must not be empty"
[ -n "$DERP_CERT_DIR" ] || fail "DERP_CERT_DIR must not be empty"
[ -n "$DERP_DOMAIN" ] || fail "DERP_DOMAIN must not be empty"

case "$DERP_CERT_MODE" in
  letsencrypt|manual|gcp) ;;
  *) fail "DERP_CERT_MODE must be letsencrypt, manual, or gcp" ;;
esac

if [ "$DERP_HTTP_PORT" != "-1" ] && ! valid_port "$DERP_HTTP_PORT"; then
  fail "DERP_HTTP_PORT must be -1 or a port from 1 to 65535"
fi
valid_port "$DERP_STUN_PORT" || fail "DERP_STUN_PORT must be a port from 1 to 65535"

DERP_STUN=$(normalize_bool "$DERP_STUN")
DERP_VERIFY_CLIENTS=$(normalize_bool "$DERP_VERIFY_CLIENTS")

# Preserve Docker command overrides. A leading derper flag is a convenient
# shorthand for docker run image --flag.
if [ "$#" -gt 0 ]; then
  case "$1" in
    -*) exec derper "$@" ;;
    *) exec "$@" ;;
  esac
fi

set -- derper \
  -a "$DERP_ADDR" \
  --http-port "$DERP_HTTP_PORT" \
  --certmode "$DERP_CERT_MODE" \
  --certdir "$DERP_CERT_DIR" \
  --hostname "$DERP_DOMAIN" \
  --stun "$DERP_STUN" \
  --stun-port "$DERP_STUN_PORT" \
  --verify-clients "$DERP_VERIFY_CLIENTS"

if [ -n "$DERP_VERIFY_CLIENT_URL" ]; then
  set -- "$@" --verify-client-url "$DERP_VERIFY_CLIENT_URL"
fi

exec "$@"
