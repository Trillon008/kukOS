#!/bin/bash

set -exou pipefail

KERNEL_VERSION="$(rpm -q --queryformat='%{evr}.%{arch}' kernel-core)"
echo "Regenerating initramfs for kernel ${KERNEL_VERSION}"

export DRACUT_NO_XATTR=1

dracut \
  -vf \
  --no-hostonly \
  --reproducible \
  "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img" \
  "${KERNEL_VERSION}"

chmod 0600 "/usr/lib/modules/${KERNEL_VERSION}/initramfs.img"
