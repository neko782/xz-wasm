#!/bin/bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "$0")/.." && pwd)
CONTAINER_TOOL=${CONTAINER_TOOL:-docker}
IMAGE_TAG=${IMAGE_TAG:-xz-wasm-builder}
DEBIAN_RELEASE=${DEBIAN_RELEASE:-bookworm}
DEBIAN_SNAPSHOT=${DEBIAN_SNAPSHOT:-20260306T000000Z}
OUT_DIR=${OUT_DIR:-$ROOT_DIR/dist}

mkdir -p "$OUT_DIR"

"$CONTAINER_TOOL" build \
	--build-arg DEBIAN_RELEASE="$DEBIAN_RELEASE" \
	--build-arg DEBIAN_SNAPSHOT="$DEBIAN_SNAPSHOT" \
	-t "$IMAGE_TAG" \
	"$ROOT_DIR"

"$CONTAINER_TOOL" run --rm \
	-e OUT_DIR=/out \
	-v "$OUT_DIR:/out" \
	"$IMAGE_TAG"
