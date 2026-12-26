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
SECURE_BOOT="${SECURE_BOOT:-0}"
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
  echo "Environment:"
  echo "  SECURE_BOOT=1  Boot the VM with UEFI Secure Boot enabled (OVMF secboot)"
  echo ""
  echo "Examples:"
  echo "  $0 build localhost/kukos-niri:latest"
  echo "  $0 run"
  echo "  SECURE_BOOT=1 $0 all localhost/kukos-niri:latest"
}

find_ovmf() {
  local candidates
  if [ "${SECURE_BOOT}" = "1" ]; then
    candidates=(
      "/usr/share/edk2/ovmf/OVMF_CODE.secboot.fd"
      "/usr/share/OVMF/OVMF_CODE.secboot.fd"
      "/usr/share/OVMF/OVMF_CODE_4M.secboot.fd"
    )
  else
    candidates=(
      "/usr/share/edk2/ovmf/OVMF_CODE.fd"
      "/usr/share/edk2-ovmf/x64/OVMF_CODE.fd"
      "/usr/share/OVMF/OVMF_CODE.fd"
      "/usr/share/OVMF/OVMF_CODE_4M.fd"
    )
  fi

  local code="" vars=""
  for path in "${candidates[@]}"; do
    if [ -f "$path" ]; then
      code="$path"
      break
    fi
  done
  [ -n "${code}" ] || return 1

  vars="${code/OVMF_CODE/OVMF_VARS}"
  [ -f "${vars}" ] || return 1

  echo "${code}|${vars}"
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

  OVMF_FILES="$(find_ovmf || true)"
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

  if [ "${SECURE_BOOT}" = "1" ]; then
    if [ -z "${OVMF_FILES}" ]; then
      echo "Error: OVMF Secure Boot firmware (OVMF_CODE.secboot.fd / OVMF_VARS.secboot.fd) not found."
      echo "Install edk2-ovmf (Fedora) or ovmf (Debian/Ubuntu)."
      exit 1
    fi
    OVMF_CODE="${OVMF_FILES%%|*}"
    OVMF_VARS_SRC="${OVMF_FILES##*|}"
    mkdir -p "${OUTPUT_DIR}"
    OVMF_VARS="${OUTPUT_DIR}/OVMF_VARS.secboot.fd"
    if [ ! -f "${OVMF_VARS}" ]; then
      cp "${OVMF_VARS_SRC}" "${OVMF_VARS}"
    fi
    echo "==> Using UEFI Secure Boot firmware: ${OVMF_CODE}"
    echo "==> Using writable NVRAM: ${OVMF_VARS}"
    QEMU_ARGS+=(
      -machine q35
      -drive "if=pflash,format=raw,readonly=on,file=${OVMF_CODE}"
      -drive "if=pflash,format=raw,file=${OVMF_VARS}"
    )
  elif [ -n "${OVMF_FILES}" ]; then
    OVMF_CODE="${OVMF_FILES%%|*}"
    echo "==> Using UEFI firmware: ${OVMF_CODE}"
    QEMU_ARGS+=(-bios "${OVMF_CODE}")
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
