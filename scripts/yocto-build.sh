#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

YOCTO_IMAGE="${YOCTO_IMAGE:-build/yocto-sandbox:kas}"
DOCKERFILE="${DOCKERFILE:-${ROOT_DIR}/docker/yocto/Dockerfile}"

# Usage:
#   ./scripts/yocto-build.sh [kas-file] [target]
# Example:
#   ./scripts/yocto-build.sh kas/qemu-x86_64.yml sandbox-rtlab-image
KAS_FILE="${1:-kas/qemu-x86_64.yml}"
TARGET="${2:-sandbox-rtlab-image}"

KAS_FILE_ABS="${ROOT_DIR}/${KAS_FILE}"
if [[ ! -f "${KAS_FILE_ABS}" ]]; then
  echo "ERROR: kas file not found: ${KAS_FILE}"
  exit 1
fi

declare -A KAS_TO_MACHINE=(
  ["kas/qemu-x86_64.yml"]="qemux86-64"
)

MACHINE="${KAS_TO_MACHINE[${KAS_FILE}]:-}"
if [[ -z "${MACHINE}" ]]; then
  echo "ERROR: Unknown kas file (no MACHINE mapping): ${KAS_FILE}"
  echo "Add it to KAS_TO_MACHINE in scripts/yocto-build.sh"
  exit 1
fi

mkdir -p "${ROOT_DIR}/downloads" "${ROOT_DIR}/sstate" "${ROOT_DIR}/build-${MACHINE}" "${ROOT_DIR}/sources"
touch "${ROOT_DIR}/.bash_history"

if [[ -z "$(docker images -q "${YOCTO_IMAGE}" 2>/dev/null)" ]]; then
  UID_ARG="$(id -u)"
  GID_ARG="$(id -g)"
  DOCKER_BUILDKIT=1 docker build \
    -t "${YOCTO_IMAGE}" \
    --build-arg USER_UID="${UID_ARG}" \
    --build-arg USER_GID="${GID_ARG}" \
    -f "${DOCKERFILE}" \
    "${ROOT_DIR}"
fi

exec docker run --rm -t \
  -v "${ROOT_DIR}:/workdir" \
  -w /workdir \
  -e DL_DIR=/workdir/downloads \
  -e SSTATE_DIR=/workdir/sstate \
  -e HISTFILE=/workdir/.bash_history \
  "${YOCTO_IMAGE}" \
  bash -lc "kas build '${KAS_FILE}' -- '${TARGET}'"
