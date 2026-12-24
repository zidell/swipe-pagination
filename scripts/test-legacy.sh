#!/bin/sh
set -eu
runtime=${CONTAINER_RUNTIME:-docker}
image="swipe-pagination-compat:$$"
trap '"$runtime" image rm "$image" >/dev/null' EXIT
tar -cf - package.json package-lock.json tsconfig*.json vitest.config.ts src test scripts/legacy.Dockerfile |
  "$runtime" build --build-arg NODE_VERSION="${NODE_VERSION:-22}" -t "$image" -f scripts/legacy.Dockerfile -
"$runtime" run --rm --network none --cap-drop ALL --security-opt no-new-privileges "$image"
