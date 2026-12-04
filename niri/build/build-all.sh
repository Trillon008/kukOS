#!/bin/bash

set -exou pipefail

# 1. Repositories
/ctx/build/repos.sh

# 2. Packages
/ctx/build/packages.sh

# 3. Fonts
/ctx/build/fonts.sh

# 4. Configurations
mkdir -p /etc/greetd /etc/niri /etc/skel/.config/niri
cp -r /ctx/etc/greetd/config.toml /etc/greetd/config.toml
cp -r /ctx/etc/niri/config.kdl /etc/niri/config.kdl
cp -r /ctx/etc/skel/. /etc/skel/

# 5. Enable systemd services
systemctl set-default graphical.target
systemctl enable greetd.service

# 6. Clean up
rm -rf /ctx
