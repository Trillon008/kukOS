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

# Prepare temporary home & runtime dirs for clean isolated testing
TEST_TMP_DIR="$(mktemp -d -t kukos-niri-test-XXXXXX)"
TEST_HOME="${TEST_TMP_DIR}/home"
TEST_RUNTIME="${TEST_TMP_DIR}/runtime"
mkdir -p "${TEST_HOME}" "${TEST_RUNTIME}"
chmod 700 "${TEST_RUNTIME}"

# Clean up temporary directories on exit
trap 'rm -rf "${TEST_TMP_DIR}"' EXIT

# Prepare device arguments (GPU acceleration)
DEVICE_ARGS=()
if [ -d "/dev/dri" ]; then
  DEVICE_ARGS+=(--device /dev/dri)
fi

# Prepare display mount arguments
DISPLAY_ARGS=()
if [ -n "${WAYLAND_DISPLAY:-}" ]; then
  # Mount host wayland socket as host-wayland-0 so it does not collide
  # with Niri's own nested wayland socket!
  DISPLAY_ARGS+=(
    -v "${XDG_RUNTIME_DIR}/${WAYLAND_DISPLAY}:/tmp/host-wayland-0:ro"
    -e WAYLAND_DISPLAY="host-wayland-0"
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

echo "==> Starting nested Niri compositor with isolated home..."
echo "    Close the Niri window or press Mod+Shift+E to exit."

podman run --rm -it \
  --ipc=host \
  --security-opt label=disable \
  --userns=keep-id \
  "${DEVICE_ARGS[@]}" \
  "${DISPLAY_ARGS[@]}" \
  -v "${TEST_HOME}:/home/testuser:rw" \
  -v "${TEST_RUNTIME}:/tmp/runtime:rw" \
  -e HOME="/home/testuser" \
  -e XDG_RUNTIME_DIR="/tmp/runtime" \
  -e XDG_CURRENT_DESKTOP="niri" \
  "${IMAGE_NAME}" \
  sh -c '
    if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] && command -v dbus-run-session >/dev/null 2>&1; then
      exec dbus-run-session -- niri
    else
      exec niri
    fi
  '
