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

# Prepare temporary home dir for clean isolated testing (avoids permission errors)
TEST_TMP_DIR="$(mktemp -d -t kukos-niri-test-XXXXXX)"
TEST_HOME="${TEST_TMP_DIR}/home"
mkdir -p "${TEST_HOME}"

# Clean up temporary directory on exit
trap 'rm -rf "${TEST_TMP_DIR}"' EXIT

# Prepare device arguments (GPU acceleration)
DEVICE_ARGS=()
if [ -d "/dev/dri" ]; then
  DEVICE_ARGS+=(--device /dev/dri)
fi

# Prepare display mount arguments
DISPLAY_ARGS=()
if [ -n "${WAYLAND_DISPLAY:-}" ]; then
  # Wayland clients look for $XDG_RUNTIME_DIR/$WAYLAND_DISPLAY
  # We mount the host socket to /tmp/wayland-0 with XDG_RUNTIME_DIR=/tmp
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

# Share DBus session bus with host if available, so Noctalia and desktop services
# can immediately communicate without requiring a separate daemon in container
if [ -S "${XDG_RUNTIME_DIR}/bus" ]; then
  DISPLAY_ARGS+=(
    -v "${XDG_RUNTIME_DIR}/bus:/tmp/host-session-bus:rw"
    -e DBUS_SESSION_BUS_ADDRESS="unix:path=/tmp/host-session-bus"
  )
fi

# Mount system bus if available
if [ -S "/run/dbus/system_bus_socket" ]; then
  DISPLAY_ARGS+=(-v "/run/dbus/system_bus_socket:/run/dbus/system_bus_socket:ro")
fi

echo "==> Starting nested Niri compositor..."
echo "    Close the Niri window or press Mod+Shift+E to exit."

podman run --rm -it \
  --ipc=host \
  --security-opt label=disable \
  --userns=keep-id \
  "${DEVICE_ARGS[@]}" \
  "${DISPLAY_ARGS[@]}" \
  -v "${TEST_HOME}:/home/testuser:rw" \
  -e HOME="/home/testuser" \
  -e XDG_RUNTIME_DIR="/tmp" \
  -e XDG_CURRENT_DESKTOP="niri" \
  "${IMAGE_NAME}" \
  niri
