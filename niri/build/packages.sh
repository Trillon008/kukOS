#!/bin/bash

set -exou pipefail

# ==============================================================================
# BASE SYSTEM
# System tools, networking, CLI utilities and base fonts
# ==============================================================================
BASE_PACKAGES=(
  bat
  bluez
  bluez-obexd
  btop
  chrony
  dbus-daemon
  dracut
  dejavu-sans-fonts
  distrobox
  fastfetch
  flatpak
  fontconfig
  google-noto-color-emoji-fonts
  google-noto-sans-fonts
  NetworkManager
  openssh-server
  restic
  ripgrep
  starship
  tailscale
)

dnf5 install -y --skip-unavailable "${BASE_PACKAGES[@]}"

# ==============================================================================
# WIFI
# NetworkManager's Wi-Fi plugin lives in NetworkManager-wifi, which is NOT
# pulled in by the base NetworkManager package. wpa_supplicant is the backend,
# linux-firmware provides the device firmware, wireless-regdb the regulatory DB.
# ==============================================================================
WIFI_PACKAGES=(
  NetworkManager-wifi
  iw
  linux-firmware
  wireless-regdb
  wpa_supplicant
)

dnf5 install -y --skip-unavailable "${WIFI_PACKAGES[@]}"

# ==============================================================================
# VPN / WIREGUARD
# NetworkManager has native WireGuard support (built into NetworkManager + the
# kernel wireguard module, no extra NM plugin on Fedora). wireguard-tools
# provides wg/wg-quick, nm-connection-editor allows creating/editing profiles.
# Noctalia's NetworkManager control center lists wireguard profiles as VPNs and
# can activate/deactivate them.
# ==============================================================================
VPN_PACKAGES=(
  nm-connection-editor
  wireguard-tools
)

dnf5 install -y --skip-unavailable "${VPN_PACKAGES[@]}"

# ==============================================================================
# LUKS / ENCRYPTION / TPM
# Already present in fedora-bootc standard, listed explicitly for clarity
# ==============================================================================
LUKS_PACKAGES=(
  clevis
  clevis-dracut
  clevis-luks
  clevis-pin-tpm2
  clevis-systemd
  cryptsetup
  cryptsetup-libs
  keyutils
  lvm2
  tpm2-tools
  tpm2-tss
)

dnf5 install -y --skip-unavailable "${LUKS_PACKAGES[@]}"

# ==============================================================================
# NIRI DESKTOP
# Compositor, shell, greeter, portals and desktop integration
# ==============================================================================
NIRI_PACKAGES=(
  brightnessctl
  gnome-keyring
  greetd
  greetd-selinux
  neovim
  niri
  noctalia
  playerctl
  polkit-kde
  qt6-qtwayland
  tuigreet
  wezterm
  wl-clipboard
  xdg-desktop-portal
  xdg-desktop-portal-gnome
  xdg-desktop-portal-gtk
  xdg-user-dirs
  xorg-x11-server-Xwayland
)

dnf5 install -y --skip-unavailable "${NIRI_PACKAGES[@]}"

# ==============================================================================
# MULTIMEDIA
# Graphics stack, audio/video, codecs (repo configured in repos.sh)
# ==============================================================================
MULTIMEDIA_PACKAGES=(
  ffmpeg
  ffmpeg-libs
  libglvnd-gles
  mesa-dri-drivers
  mesa-libEGL
  mesa-libGL
  mesa-vulkan-drivers
  mpv
  pipewire
  pipewire-pulseaudio
  wireplumber
  yt-dlp
)

dnf5 install -y --skip-unavailable "${MULTIMEDIA_PACKAGES[@]}"

# Replace Fedora's crippled Mesa/VA-API/libheif with full-featured versions
# from negativo17 fedora-multimedia (same overrides as Universal Blue main)
MULTIMEDIA_OVERRIDES=(
  intel-gmmlib
  intel-mediasdk
  libheif
  libva
  libva-intel-media-driver
  mesa-dri-drivers
  mesa-filesystem
  mesa-libEGL
  mesa-libGL
  mesa-libgbm
  mesa-vulkan-drivers
)

dnf5 distro-sync -y --skip-unavailable --repo=fedora-multimedia "${MULTIMEDIA_OVERRIDES[@]}"

## Ladspa audio filter (DeepFilterNet)
mkdir -p /usr/lib64/ladspa
curl -fLs --create-dirs \
  -o /usr/lib64/ladspa/libdeep.so \
  https://github.com/Rikorose/DeepFilterNet/releases/download/v0.5.6/libdeep_filter_ladspa-0.5.6-x86_64-unknown-linux-gnu.so || true

# ==============================================================================
# CLEANUP
# ==============================================================================
dnf5 autoremove -y && dnf5 clean all
