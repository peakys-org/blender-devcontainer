#!/usr/bin/env bash
# Usage: repository.sh [EXTENSION_PATH] [REPO_OUT_DIR]
#
# Treats EXTENSION_PATH (default ".", the repository root) as a single Blender
# extension: validates it, builds its package, and generates a static Blender
# extensions repository under REPO_OUT_DIR (default "repository") containing the
# package .zip plus index.json / index.html.
#
# Requires `blender` (latest, with the `extension` command) and `xvfb-run` on
# PATH. Intended to be run from the extension repository root in CI.

set -euo pipefail

EXTENSION_PATH="${1:-.}"
REPO_OUT_DIR="${2:-repository}"

if [ ! -f "${EXTENSION_PATH}/blender_manifest.toml" ]; then
    echo "No blender_manifest.toml found under '${EXTENSION_PATH}'." >&2
    exit 1
fi

# Run the Blender extension command headlessly.
run() {
    xvfb-run --auto-servernum blender --command extension "$@"
}

# Build into a temporary directory outside REPO_OUT_DIR so the generated
# repository is never part of the package being built.
build_dir="$(mktemp -d)"
trap 'rm -rf "${build_dir}"' EXIT

echo "::group::Validate ${EXTENSION_PATH}"
run validate "${EXTENSION_PATH}"
echo "::endgroup::"

echo "::group::Build ${EXTENSION_PATH}"
run build --source-dir "${EXTENSION_PATH}" --output-dir "${build_dir}" --verbose
echo "::endgroup::"

echo "::group::Generate repository ${REPO_OUT_DIR}"
rm -rf "${REPO_OUT_DIR}"
mkdir -p "${REPO_OUT_DIR}"
cp "${build_dir}"/*.zip "${REPO_OUT_DIR}/"
run server-generate --repo-dir "${REPO_OUT_DIR}" --html
echo "::endgroup::"

echo "Generated repository under '${REPO_OUT_DIR}':"
ls -la "${REPO_OUT_DIR}"
