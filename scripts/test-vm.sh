#!/usr/bin/env bash
# ==============================================================================
# KukOS Niri - Test in QEMU Virtual Machine via bootc
# ==============================================================================
# This script converts a bootc/ostree container image into a bootable QCOW2 disk
# and runs it inside a QEMU/KVM virtual machine with UEFI support.
# ==============================================================================

set -euo pipefail

ACTION="${1:-all}"
IMAGE_NAME="${2:-localhost/kukos-niri:latest}"
OUTPUT_DIR="$(pwd)/build-vm"
DISK_IMAGE="${OUTPUT_DIR}/qcow2/disk.qcow2"

show_help() {
  echo "Usage: $0 [build|run|all] [image_name]"
  echo ""
  echo "Commands:"
  echo "  build [image]  Build QCOW2 disk image from container using bootc-image-builder"
  echo "  run            Run existing QCOW2 disk image in QEMU"
  echo "  all [image]    Build disk image if missing, then launch VM (default)"
  echo ""
  echo "Examples:"
  echo "  $0 build localhost/kukos-niri:latest"
  echo "  $0 run"
  echo "  $0 all localhost/kukos-niri:latest"
}

find_ovmf() {
  local candidates=(
    "/usr/share/edk2/ovmf/OVMF_CODE.fd"
    "/usr/share/edk2-ovmf/x64/OVMF_CODE.fd"
    "/usr/share/OVMF/OVMF_CODE.fd"
    "/usr/share/OVMF/OVMF_CODE_4M.fd"
  )
  for path in "${candidates[@]}"; do
    if [ -f "$path" ]; then
      echo "$path"
      return 0
    fi
  done
  return 1
}

build_disk() {
  echo "==> Building QCOW2 disk image from ${IMAGE_NAME} using bootc-image-builder..."
  mkdir -p "${OUTPUT_DIR}"

  sudo podman run \
    --rm \
    -it \
    --privileged \
    --pull=newer \
    --security-opt label=type:unconfined_t \
    -v "${OUTPUT_DIR}":/output \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    quay.io/centos-bootc/bootc-image-builder:latest \
    --type qcow2 \
    --local \
    "${IMAGE_NAME}"

  echo "==> Disk image created at ${DISK_IMAGE}"
}

run_vm() {
  if [ ! -f "${DISK_IMAGE}" ]; then
    echo "Error: Disk image not found at ${DISK_IMAGE}. Run '$0 build' first."
    exit 1
  fi

  OVMF_BIOS="$(find_ovmf || true)"
  QEMU_ARGS=(
    -enable-kvm
    -cpu host
    -m 4096
    -smp 4
    -drive "file=${DISK_IMAGE},format=qcow2,if=virtio"
    -device virtio-vga
    -device virtio-net-pci,netdev=net0
    -netdev user,id=net0,hostfwd=tcp::2222-:22
  )

  if [ -n "${OVMF_BIOS}" ]; then
    echo "==> Using UEFI firmware: ${OVMF_BIOS}"
    QEMU_ARGS+=(-bios "${OVMF_BIOS}")
  else
    echo "==> Warning: OVMF UEFI firmware not found, starting with default BIOS."
  fi

  echo "==> Starting QEMU VM (SSH forwarded on localhost:2222)..."
  qemu-system-x86_64 "${QEMU_ARGS[@]}"
}

case "${ACTION}" in
  build)
    build_disk
    ;;
  run)
    run_vm
    ;;
  all)
    if [ ! -f "${DISK_IMAGE}" ]; then
      build_disk
    fi
    run_vm
    ;;
  -h|--help|help)
    show_help
    ;;
  *)
    echo "Unknown command: ${ACTION}"
    show_help
    exit 1
    ;;
esac
