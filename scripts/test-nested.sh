#!/usr/bin/env bash
# ==============================================================================
# KukOS Niri - Test in Nested Wayland Session
# ==============================================================================
# This script launches the containerized Niri + Noctalia desktop as a nested
# Wayland window inside your active Wayland or X11 desktop session.
# ==============================================================================

set -euo pipefail

IMAGE_NAME="${1:-localhost/kukos-niri:latest}"

echo "==> Preparing to launch nested session with image: ${IMAGE_NAME}"

# Verify Wayland or X11 display
if [ -z "${WAYLAND_DISPLAY:-}" ] && [ -z "${DISPLAY:-}" ]; then
  echo "Error: Neither WAYLAND_DISPLAY nor DISPLAY is set. Please run inside a desktop session."
  exit 1
fi

# Prepare device arguments
DEVICE_ARGS=()
if [ -d "/dev/dri" ]; then
  DEVICE_ARGS+=(--device /dev/dri)
fi

# Prepare display mount arguments
DISPLAY_ARGS=()
if [ -n "${WAYLAND_DISPLAY:-}" ]; then
  DISPLAY_ARGS+=(
    -v "${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}:/tmp/wayland-0:ro"
    -e WAYLAND_DISPLAY="wayland-0"
  )
fi

if [ -n "${DISPLAY:-}" ]; then
  DISPLAY_ARGS+=(
    -v "/tmp/.X11-unix:/tmp/.X11-unix:ro"
    -e DISPLAY="${DISPLAY}"
  )
fi

echo "==> Starting nested Niri compositor..."
echo "    Close the Niri window or press Mod+Shift+E to exit."

podman run --rm -it \
  --ipc=host \
  --security-opt label=disable \
  --userns=keep-id \
  "${DEVICE_ARGS[@]}" \
  "${DISPLAY_ARGS[@]}" \
  -e XDG_RUNTIME_DIR="/tmp" \
  -e XDG_CURRENT_DESKTOP="niri" \
  "${IMAGE_NAME}" \
  niri
