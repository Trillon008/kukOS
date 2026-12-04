#!/bin/bash

set -exou pipefail

## Ladspa audio filter (DeepFilterNet)
mkdir -p /usr/lib64/ladspa
curl -fLs --create-dirs -o /usr/lib64/ladspa/libdeep.so https://github.com/Rikorose/DeepFilterNet/releases/download/v0.5.6/libdeep_filter_ladspa-0.5.6-x86_64-unknown-linux-gnu.so || true

dnf5 update -y && dnf5 install -y --skip-unavailable \
  bat \
  brightnessctl \
  btop \
  dbus-daemon \
  fastfetch \
  greetd \
  greetd-selinux \
  loupe \
  mate-polkit \
  mpv \
  nautilus \
  neovim \
  niri \
  noctalia \
  playerctl \
  restic \
  ripgrep \
  starship \
  tailscale \
  tuigreet \
  wezterm \
  xdg-desktop-portal-gnome \
  xdg-user-dirs \
  yt-dlp

dnf5 autoremove -y && dnf5 clean all
