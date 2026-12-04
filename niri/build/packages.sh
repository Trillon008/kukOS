#!/bin/bash

set -exou pipefail

## Ladspa audio filter (DeepFilterNet)
mkdir -p /usr/lib64/ladspa
wget -qcO /usr/lib64/ladspa/libdeep.so https://github.com/Rikorose/DeepFilterNet/releases/download/v0.5.6/libdeep_filter_ladspa-0.5.6-x86_64-unknown-linux-gnu.so || true

dnf5 update -y && dnf5 install -y \
  adwaita-icon-theme \
  bat \
  brightnessctl \
  btop \
  fastfetch \
  gnome-themes-extra \
  greetd \
  greetd-selinux \
  libheif \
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
  sound-theme-freedesktop \
  starship \
  tailscale \
  tuigreet \
  wezterm \
  wl-clipboard \
  xdg-desktop-portal \
  xdg-desktop-portal-gnome \
  xdg-user-dirs \
  yt-dlp

dnf5 autoremove -y && dnf5 clean all
