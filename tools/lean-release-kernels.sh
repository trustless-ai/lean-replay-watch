#!/bin/bash
# Fetch the official Lean release that bundles the external kernels, check it against the digest GitHub publishes,
# extract nanoda and con-leche, and check each binary against its pinned sha256.
# Usage: tools/lean-release-kernels.sh [DIR]   (needs curl, zstd, tar)
set -euo pipefail
VERSION=${VERSION:-v4.35.0}
ASSET=${ASSET:-lean-4.35.0-linux.tar.zst}
ASSET_SHA256=${ASSET_SHA256:-7289597a44543246c9227b8cae501767e095ce17f6d448b95fc4a8dc97268f6d}   # GitHub's digest for the asset
NANODA_SHA256=${NANODA_SHA256:-cbf13950fc4a48f635a0beceeb5ed32dd82568b870cfd081b6391c1f2cf02ba5}
CONLECHE_SHA256=${CONLECHE_SHA256:-23a32522ea2c79f4ec8b48916272b37a423bda171e57cd83cfcf142eec50e621}
DIR=${1:-kernels}
mkdir -p "$DIR" && cd "$DIR"
curl -sSfL -o "$ASSET" "https://github.com/leanprover/lean4/releases/download/$VERSION/$ASSET"
echo "$ASSET_SHA256  $ASSET" | sha256sum -c -
top=${ASSET%.tar.zst}
tar --zstd -xf "$ASSET" "$top/bin/nanoda_bin" "$top/bin/con-leche"
printf '%s  %s\n' "$NANODA_SHA256" "$top/bin/nanoda_bin" "$CONLECHE_SHA256" "$top/bin/con-leche" | sha256sum -c -
rm -f "$ASSET"
echo "kernels ready in $DIR/$top/bin"
