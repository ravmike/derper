# derper

ghcr.io/ravmike/derper packages the upstream Tailscale DERP server from the
exact **v1.102.2** annotated tag. It is a small compatibility image for an
existing Docker deployment, not a replacement for Tailscale's operational
guidance.

The published image supports linux/amd64 and linux/arm64.

## Provenance

| Item | Value |
| --- | --- |
| Upstream tag | v1.102.2 |
| Annotated tag object | 6cac918179d4d673bfebe2fc74f81183ddd73fea |
| Peeled source commit | eb67e5dcbe145d63e1128b9b4b630f8a82da101f |
| Upstream module toolchain requirement | Go 1.26.5 |

The Dockerfile fetches the annotated tag and checks that it peels to the
recorded commit. Go module checksums, pinned base-image manifest digests,
trimmed build paths, disabled VCS embedding, and an empty Go build ID make
equivalent build inputs reproducible. Run make verify-upstream to recheck the
tag before a release.

The image records its upstream source, tag, and commit in both OCI-standard
labels and io.ravmike.derper.upstream.* labels. The binary reports 1.102.2 for
derper --version.

## Image contract

The entrypoint maps the existing environment variables directly to upstream
cmd/derper flags:

| Environment variable | Upstream flag | Default |
| --- | --- | --- |
| DERP_ADDR | -a | :443 |
| DERP_CERT_DIR | --certdir | /var/lib/derper/certs |
| DERP_CERT_MODE | --certmode | letsencrypt |
| DERP_DOMAIN | --hostname | derp.tailscale.com |
| DERP_HTTP_PORT | --http-port | 80 |
| DERP_STUN | --stun | true |
| DERP_STUN_PORT | --stun-port | 3478 |
| DERP_VERIFY_CLIENTS | --verify-clients | false |
| DERP_VERIFY_CLIENT_URL | --verify-client-url | unset (flag omitted) |

Boolean settings accept true/false (case-insensitive) and 1/0. The entrypoint
rejects invalid booleans, certificate modes, and ports before it starts the
server. It leaves a supplied Docker command alone; docker run image --version
is shorthand for derper --version.

Manual certificate mode follows upstream's required filenames:

~~~
${DERP_CERT_DIR}/${DERP_DOMAIN}.crt
${DERP_CERT_DIR}/${DERP_DOMAIN}.key
~~~

For example, a service already exposing DERP TLS itself on port 8444 can use:

~~~yaml
image: ghcr.io/ravmike/derper:v1.102.2
environment:
  DERP_ADDR: :8444
  DERP_CERT_DIR: /certs
  DERP_CERT_MODE: manual
  DERP_DOMAIN: relay.example.net
  DERP_HTTP_PORT: -1
  DERP_STUN: "true"
  DERP_STUN_PORT: "3479"
  DERP_VERIFY_CLIENTS: "true"
volumes:
  - /host/certs:/certs:ro
ports:
  - 8444:8444/tcp
  - 3479:3479/udp
~~~

If DERP_VERIFY_CLIENTS=true, the upstream DERP guidance requires a local
tailscaled built from the same Tailscale source revision and able to see the
clients in its ACL. DERP performs a protocol switch inside TLS: do not put it
behind an HTTP reverse proxy. See the upstream
[DERP guide](https://github.com/tailscale/tailscale/tree/v1.102.2/cmd/derper).

## Releases and verification

Pushing a repository tag builds and publishes the multi-platform manifest,
BuildKit SPDX SBOM, and SLSA provenance. GitHub Actions then uses Sigstore
keyless signing for the immutable manifest digest.

~~~sh
make test
make verify-upstream
docker buildx build --platform linux/amd64,linux/arm64 -t derper:local .
~~~

To verify a released image after installing Cosign:

~~~sh
cosign verify \
  --certificate-identity-regexp='https://github.com/ravmike/derper/.github/workflows/release.yml@refs/tags/.*' \
  --certificate-oidc-issuer='https://token.actions.githubusercontent.com' \
  ghcr.io/ravmike/derper@sha256:<immutable-manifest-digest>
~~~

The package and repository are public. BSD-3-Clause terms and the upstream
attribution are available in LICENSE, NOTICE, and the image at
/usr/share/licenses/derper/.
