#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

YOCTO_IMAGE="${YOCTO_IMAGE:-build/yocto-sandbox:kas}"
DOCKERFILE="${DOCKERFILE:-${ROOT_DIR}/docker/yocto/Dockerfile}"

# Usage:
#   ./scripts/yocto-start.sh [kas-file]
# Examples:
#   ./scripts/yocto-start.sh kas/qemu-x86_64-mainline.yml
#   ./scripts/yocto-start.sh kas/qemu-x86_64-rt.yml
KAS_FILE="${1:-kas/qemu-x86_64.yml}"
KAS_FILE_ABS="${ROOT_DIR}/${KAS_FILE}"

if [[ ! -f "${KAS_FILE_ABS}" ]]; then
  echo "ERROR: kas file not found: ${KAS_FILE}"
  exit 1
fi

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
  echo "Add it to KAS_TO_MACHINE and KAS_TO_BUILDDIR in scripts/yocto-start.sh"
  exit 1
fi

# Conventional workspace dirs at repo root
mkdir -p \
  "${ROOT_DIR}/downloads" \
  "${ROOT_DIR}/sstate" \
  "${ROOT_DIR}/${BUILD_DIR_NAME}" \
  "${ROOT_DIR}/sources"

touch "${ROOT_DIR}/.bash_history"

# Build image if missing (match host UID/GID for clean bind-mount permissions)
if [[ -z "$(docker images -q "${YOCTO_IMAGE}" 2>/dev/null)" ]]; then
  UID_ARG="$(id -u)"
  GID_ARG="$(id -g)"

  if docker buildx version >/dev/null 2>&1; then
    echo "Using BuildKit (buildx detected)"
    DOCKER_BUILDKIT=1 docker build \
      -t "${YOCTO_IMAGE}" \
      --build-arg USER_UID="${UID_ARG}" \
      --build-arg USER_GID="${GID_ARG}" \
      -f "${DOCKERFILE}" \
      "${ROOT_DIR}"
  else
    echo "BuildKit not available, using legacy docker builder"
    DOCKER_BUILDKIT=0 docker build \
      -t "${YOCTO_IMAGE}" \
      --build-arg USER_UID="${UID_ARG}" \
      --build-arg USER_GID="${GID_ARG}" \
      -f "${DOCKERFILE}" \
      "${ROOT_DIR}"
  fi
fi

# Interactive kas-provisioned environment; run bitbake manually inside.
exec docker run --rm -it \
  -v "${ROOT_DIR}:/workdir" \
  -w /workdir \
  -e KAS_WORK_DIR=/workdir \
  -e KAS_BUILD_DIR="/workdir/${BUILD_DIR_NAME}" \
  -e SHELL=/bin/bash \
  -e TERM=xterm-256color \
  -e DL_DIR=/workdir/downloads \
  -e SSTATE_DIR=/workdir/sstate \
  -e HISTFILE=/workdir/.bash_history \
  "${YOCTO_IMAGE}" \
  bash -lc "kas shell '${KAS_FILE}'"
