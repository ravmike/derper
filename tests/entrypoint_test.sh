#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
mkdir -p "$tmp/bin"

cat > "$tmp/bin/derper" <<'EOF'
#!/bin/sh
for arg do
  echo "$arg"
done
EOF
chmod +x "$tmp/bin/derper"

assert_equal() {
  expected=$1
  actual=$2
  description=$3
  if [ "$actual" != "$expected" ]; then
    echo "$description" >&2
    echo "expected:" >&2
    echo "$expected" >&2
    echo "actual:" >&2
    echo "$actual" >&2
    exit 1
  fi
}

expected_default='-a
:443
--http-port
80
--certmode
letsencrypt
--certdir
/var/lib/derper/certs
--hostname
derp.tailscale.com
--stun
true
--stun-port
3478
--verify-clients
false'
actual_default=$(env -i PATH="$tmp/bin:$PATH" HOME="$tmp/home" "$root/entrypoint.sh")
assert_equal "$expected_default" "$actual_default" 'default environment mapping failed'

expected_existing='-a
:8444
--http-port
-1
--certmode
manual
--certdir
/certs
--hostname
relay.h.ravmike.org
--stun
true
--stun-port
3479
--verify-clients
true
--verify-client-url
http://admission.local/allow'
actual_existing=$(env -i PATH="$tmp/bin:$PATH" HOME="$tmp/home" \
  DERP_ADDR=:8444 \
  DERP_CERT_DIR=/certs \
  DERP_CERT_MODE=manual \
  DERP_DOMAIN=relay.h.ravmike.org \
  DERP_HTTP_PORT=-1 \
  DERP_STUN=1 \
  DERP_STUN_PORT=3479 \
  DERP_VERIFY_CLIENTS=TRUE \
  DERP_VERIFY_CLIENT_URL=http://admission.local/allow \
  "$root/entrypoint.sh")
assert_equal "$expected_existing" "$actual_existing" 'existing environment mapping failed'

actual_override=$(env -i PATH="$tmp/bin:$PATH" HOME="$tmp/home" "$root/entrypoint.sh" --version)
assert_equal '--version' "$actual_override" 'leading flag override failed'

for invalid in \
  'DERP_STUN=maybe' \
  'DERP_VERIFY_CLIENTS=perhaps' \
  'DERP_HTTP_PORT=0' \
  'DERP_STUN_PORT=65536' \
  'DERP_CERT_MODE=unknown'; do
  if env -i PATH="$tmp/bin:$PATH" HOME="$tmp/home" "$invalid" "$root/entrypoint.sh" >/dev/null 2>&1; then
    echo "invalid setting unexpectedly succeeded: $invalid" >&2
    exit 1
  fi
done

echo 'entrypoint contract tests passed'
