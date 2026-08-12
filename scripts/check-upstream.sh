#!/bin/sh
# Verify the official annotated tag before creating a release image.
set -eu

repo=https://github.com/tailscale/tailscale
tag=v1.102.2
tag_object=6cac918179d4d673bfebe2fc74f81183ddd73fea
revision=eb67e5dcbe145d63e1128b9b4b630f8a82da101f

actual_tag=$(git ls-remote "$repo" "refs/tags/$tag" | awk 'NR == 1 { print $1 }')
actual_revision=$(git ls-remote "$repo" "refs/tags/$tag^{}" | awk 'NR == 1 { print $1 }')

[ "$actual_tag" = "$tag_object" ] || {
  echo "unexpected $tag object: $actual_tag" >&2
  exit 1
}
[ "$actual_revision" = "$revision" ] || {
  echo "unexpected $tag peeled commit: $actual_revision" >&2
  exit 1
}

echo "$tag resolves to $revision"
