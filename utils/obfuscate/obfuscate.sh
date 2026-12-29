#!/usr/bin/env bash
# Usage: .github/workflows/obfuscate.sh [--build-arg <NAME>=<value>] ...
# Obfuscates the whole repository. Intended to be run from the CI workflow,
# with the current directory set to the repository root.
# All arguments are passed to `docker buildx build` as is.

set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "$(realpath "$0")")" && pwd)

readonly DOCKERFILE="${SCRIPT_DIR}/obfuscate.Dockerfile"

docker buildx build \
    --output type=local,dest=. \
    --file "${DOCKERFILE}" \
    "$@" \
    .
