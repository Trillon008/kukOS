#!/usr/bin/env bash
# ==============================================================================
# KukOS Niri - Local Build Script
# ==============================================================================
# Automatically sets the build context to the repository root so that
# `COPY /niri /ctx` resolves correctly, just like in GitHub Actions.
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

IMAGE_TAG="${1:-localhost/kukos-niri:latest}"

echo "==> Build context root: ${REPO_ROOT}"
echo "==> Target image tag:   ${IMAGE_TAG}"

cd "${REPO_ROOT}"

if command -v podman &>/dev/null; then
  BUILD_CMD="podman"
elif command -v buildah &>/dev/null; then
  BUILD_CMD="buildah bud"
elif command -v docker &>/dev/null; then
  BUILD_CMD="docker"
else
  echo "Error: Neither podman, buildah nor docker was found."
  exit 1
fi

echo "==> Running build with ${BUILD_CMD}..."
${BUILD_CMD} build -t "${IMAGE_TAG}" -f niri/Containerfile .

echo ""
echo "==> Build successful: ${IMAGE_TAG}"
echo "==> Next steps to test:"
echo "    - Nested desktop: ./scripts/test-nested.sh ${IMAGE_TAG}"
echo "    - QEMU VM:        ./scripts/test-vm.sh all ${IMAGE_TAG}"
