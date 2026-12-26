# KukOS

## Desktop
A Fedora Atomic desktop to use as daily driver.  
Not much junk  
Based on [Fedora Kinoite](https://fedoraproject.org/atomic-desktops)

## Niri
A minimal, keyboard-driven Wayland desktop image based on [Fedora bootc](https://fedoraproject.org/bootc/).  
- **Compositor**: [Niri](https://github.com/niri-wm/niri) (scrollable-tiling Wayland compositor)
- **Desktop Shell**: [Noctalia](https://github.com/noctalia-dev/noctalia) (bars, dock, launcher, notifications, control center, wallpaper, lock screen)
- **Display Manager / Greeter**: [greetd](https://github.com/kennylevinsen/greetd) + [tuigreet](https://github.com/apognu/tuigreet)
- **Terminal**: [Wezterm](https://wezfurlong.org/wezterm/)
- **Polkit Agent**: [polkit-kde](https://invent.kde.org/plasma/polkit-kde-agent-1) (KDE / Qt6 Breeze authentication dialogs)
- **Secure Boot**: Supported out of the box with Fedora's signed kernel and shim for AMD / Intel GPUs.

### Testing Niri Builds

#### Option 1: Nested Wayland Session (Fastest)
Run the containerized session in a window on your existing desktop:
```bash
# 1. Build image locally:
podman build -t localhost/kukos-niri:latest -f niri/Containerfile .

# 2. Run nested session:
./scripts/test-nested.sh localhost/kukos-niri:latest
```

#### Option 2: Full QEMU Virtual Machine via bootc
Build a bootable `.qcow2` disk using `bootc-image-builder` and run it in QEMU:
```bash
./scripts/test-vm.sh all localhost/kukos-niri:latest

# Same with Secure Boot enabled in the VM (OVMF secboot):
SECURE_BOOT=1 ./scripts/test-vm.sh all localhost/kukos-niri:latest
```

## Server
An atomic server image  
Based on: [Ucore](https://universal-blue.org/)

## Gamerig
A vanilla bazzite nvidia image with some firmware added. See gamerig/Readme  
Based on: [Bazzite](https://bazzite.gg/)
