#!/bin/bash

set -exou pipefail

# 1. Repositories
/ctx/build/repos.sh

# 2. Packages
/ctx/build/packages.sh

# 3. Fonts
/ctx/build/fonts.sh

# 4. Initramfs (must be regenerated after package installs; includes crypt/lvm/clevis)
/ctx/build/initramfs.sh

# 5. Configurations
mkdir -p /etc/greetd /etc/niri /etc/skel/.config/niri /usr/lib/sysusers.d /usr/lib/tmpfiles.d
cp /ctx/etc/greetd/config.toml /etc/greetd/config.toml
cp /ctx/etc/niri/config.kdl /etc/niri/config.kdl
cp /ctx/etc/sysusers.d/greeter.conf /usr/lib/sysusers.d/greeter.conf
cp /ctx/etc/tmpfiles.d/greeter.conf /usr/lib/tmpfiles.d/greeter.conf
cp -r /ctx/etc/skel/. /etc/skel/

# Create system users/groups declared in sysusers.d (greeter, greetd, ...)
systemd-sysusers

# 6. Enable systemd services
# greetd.service has Alias=display-manager.service; graphical.target wants it
systemctl set-default graphical.target
systemctl enable greetd.service
systemctl enable NetworkManager.service

# 7. Clean up
rm -rf /ctx
