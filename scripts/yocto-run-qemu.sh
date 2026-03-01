#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Usage:
#   ./scripts/yocto-run-qemu.sh [kas-file]
# Examples:
#   ./scripts/yocto-run-qemu.sh kas/qemu-x86_64-mainline.yml
#   ./scripts/yocto-run-qemu.sh kas/qemu-x86_64-rt.yml
KAS_FILE="${1:-kas/qemu-x86_64.yml}"

# Explicit mapping table (robust; no YAML parsing)
declare -A KAS_TO_MACHINE=(
  ["kas/qemu-x86_64.yml"]="qemux86-64"
  ["kas/qemu-x86_64-mainline.yml"]="qemux86-64"
  ["kas/qemu-x86_64-rt.yml"]="qemux86-64"
)

declare -A KAS_TO_BUILDDIR=(
  ["kas/qemu-x86_64.yml"]="build-qemux86-64"
  ["kas/qemu-x86_64-mainline.yml"]="build-qemux86-64-mainline"
  ["kas/qemu-x86_64-rt.yml"]="build-qemux86-64-rt"
)

MACHINE="${KAS_TO_MACHINE[${KAS_FILE}]:-}"
BUILD_DIR_NAME="${KAS_TO_BUILDDIR[${KAS_FILE}]:-}"

if [[ -z "${MACHINE}" || -z "${BUILD_DIR_NAME}" ]]; then
  echo "ERROR: Unknown kas file mapping: ${KAS_FILE}"
  echo "Add it to KAS_TO_MACHINE and KAS_TO_BUILDDIR in scripts/yocto-run-qemu.sh"
  exit 1
fi

BUILD_DIR="${ROOT_DIR}/${BUILD_DIR_NAME}"
DEPLOY_DIR="${BUILD_DIR}/tmp/deploy/images/${MACHINE}"

KERNEL="${DEPLOY_DIR}/bzImage"
ROOTFS="$(ls -1 "${DEPLOY_DIR}"/*${MACHINE}*.ext4 2>/dev/null | tail -n1 || true)"

if [[ ! -f "${KERNEL}" ]]; then
  echo "ERROR: Missing kernel at: ${KERNEL}"
  echo "Build first: ./scripts/yocto-build.sh ${KAS_FILE} sandbox-rtlab-image"
  exit 1
fi

if [[ -z "${ROOTFS}" || ! -f "${ROOTFS}" ]]; then
  echo "ERROR: Missing ext4 rootfs in: ${DEPLOY_DIR}"
  echo "Build first: ./scripts/yocto-build.sh ${KAS_FILE} sandbox-rtlab-image"
  exit 1
fi

# Host QEMU (keeps containers non-privileged). Requires qemu-system-x86_64 on the host.
exec qemu-system-x86_64 \
  -machine accel=kvm:tcg \
  -cpu host \
  -m 2048 \
  -nographic \
  -kernel "${KERNEL}" \
  -append "root=/dev/vda rw console=ttyS0 ip=dhcp" \
  -drive "file=${ROOTFS},format=raw,if=virtio" \
  -netdev user,id=n1,hostfwd=tcp::10022-:22 \
  -device virtio-net-pci,netdev=n1
