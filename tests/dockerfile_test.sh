#!/bin/sh
set -eu

root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
dockerfile=$root/Dockerfile

require() {
  if ! grep -Fq -- "$1" "$dockerfile"; then
    echo "Dockerfile is missing: $1" >&2
    exit 1
  fi
}

require 'FROM --platform=$BUILDPLATFORM ${GO_IMAGE} AS build'
require 'golang:1.26-alpine@sha256:'
require 'alpine:3.22@sha256:'
require 'ARG TAILSCALE_TAG=v1.102.2'
require 'ARG TAILSCALE_REVISION=eb67e5dcbe145d63e1128b9b4b630f8a82da101f'
require 'ARG TAILSCALE_SOURCE_SHA256=610de6afb173c1127f7ba5cf434931cbf45d2c28b964aad743b2a48b44806a21'
require 'ADD --checksum=sha256:${TAILSCALE_SOURCE_SHA256}'
require 'https://github.com/tailscale/tailscale/archive/${TAILSCALE_REVISION}.tar.gz'
require 'COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt'
require 'go test ./cmd/derper'
require 'GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" go build'
require 'org.opencontainers.image.version="${TAILSCALE_TAG}"'
require 'io.ravmike.derper.upstream.revision="${TAILSCALE_REVISION}"'
require 'COPY LICENSE NOTICE /usr/share/licenses/derper/'

echo 'Dockerfile provenance tests passed'
