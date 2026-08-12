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
require 'git fetch --depth=1 origin "refs/tags/${TAILSCALE_TAG}:refs/tags/${TAILSCALE_TAG}"'
require 'go test ./cmd/derper'
require 'GOOS="${TARGETOS}" GOARCH="${TARGETARCH}" go build'
require 'org.opencontainers.image.version="${TAILSCALE_TAG}"'
require 'io.ravmike.derper.upstream.revision="${TAILSCALE_REVISION}"'
require 'COPY LICENSE NOTICE /usr/share/licenses/derper/'

echo 'Dockerfile provenance tests passed'
