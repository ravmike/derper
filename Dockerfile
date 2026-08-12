# syntax=docker/dockerfile:1.7
#
# Build the Tailscale DERP server from the exact upstream v1.102.2 source
# revision. Both image bases are pinned to immutable OCI index digests.

ARG GO_IMAGE=golang:1.26-alpine@sha256:0178a641fbb4858c5f1b48e34bdaabe0350a330a1b1149aabd498d0699ff5fb2
ARG RUNTIME_IMAGE=alpine:3.22@sha256:14358309a308569c32bdc37e2e0e9694be33a9d99e68afb0f5ff33cc1f695dce
ARG TAILSCALE_TAG=v1.102.2
ARG TAILSCALE_REVISION=eb67e5dcbe145d63e1128b9b4b630f8a82da101f
ARG TAILSCALE_VERSION=1.102.2

FROM --platform=$BUILDPLATFORM ${GO_IMAGE} AS build

ARG TARGETOS
ARG TARGETARCH
ARG TAILSCALE_TAG
ARG TAILSCALE_REVISION
ARG TAILSCALE_VERSION

ENV CGO_ENABLED=0 \
    GOTOOLCHAIN=local \
    GOFLAGS="-trimpath -buildvcs=false"

RUN apk add --no-cache git

WORKDIR /src

# Fetch the annotated upstream tag and assert its peeled commit. This rejects a
# moved tag instead of silently building a different DERP version.
RUN git init . \
    && git remote add origin https://github.com/tailscale/tailscale.git \
    && git fetch --depth=1 origin "refs/tags/${TAILSCALE_TAG}:refs/tags/${TAILSCALE_TAG}" \
    && git checkout --detach "${TAILSCALE_TAG}^{commit}" \
    && test "$(git rev-parse HEAD)" = "${TAILSCALE_REVISION}"

# Exercise the upstream package before producing each platform binary.
RUN --mount=type=cache,target=/root/.cache/go-build \
    --mount=type=cache,target=/go/pkg/mod \
    go test ./cmd/derper

RUN --mount=type=cache,target=/root/.cache/go-build \
    --mount=type=cache,target=/go/pkg/mod \
    GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" go build \
      -trimpath -buildvcs=false \
      -ldflags="-s -w -buildid= -X tailscale.com/version.longStamp=${TAILSCALE_VERSION} -X tailscale.com/version.shortStamp=${TAILSCALE_VERSION} -X tailscale.com/version.gitCommitStamp=${TAILSCALE_REVISION}" \
      -o /out/derper ./cmd/derper

FROM ${RUNTIME_IMAGE} AS runtime

ARG TAILSCALE_TAG
ARG TAILSCALE_REVISION
ARG TAILSCALE_VERSION

LABEL org.opencontainers.image.title="DERP server" \
      org.opencontainers.image.description="Tailscale DERP server packaged by ravmike" \
      org.opencontainers.image.source="https://github.com/ravmike/derper" \
      org.opencontainers.image.licenses="BSD-3-Clause" \
      org.opencontainers.image.version="${TAILSCALE_TAG}" \
      org.opencontainers.image.revision="${TAILSCALE_REVISION}" \
      io.ravmike.derper.upstream.source="https://github.com/tailscale/tailscale" \
      io.ravmike.derper.upstream.version="${TAILSCALE_TAG}" \
      io.ravmike.derper.upstream.revision="${TAILSCALE_REVISION}" \
      io.ravmike.derper.upstream.binary-version="${TAILSCALE_VERSION}"

RUN apk add --no-cache ca-certificates \
    && mkdir -p /var/lib/derper/certs /usr/share/licenses/derper

COPY --from=build /out/derper /usr/local/bin/derper
COPY entrypoint.sh /usr/local/bin/entrypoint
COPY LICENSE NOTICE /usr/share/licenses/derper/

EXPOSE 80/tcp 443/tcp 3478/udp

ENTRYPOINT ["/usr/local/bin/entrypoint"]
