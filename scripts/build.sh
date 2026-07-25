#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
OUTPUT_DIR=${OUTPUT_DIR:-"${ROOT_DIR}/dist"}
VERSION=$("${ROOT_DIR}/scripts/version.sh")
PACKAGE_NAME="shenzhuo_ipk-${VERSION}-x86.fpk"
TOOL_TMP=""
STAGING_DIR=$(mktemp -d)
SOURCE_TMP=$(mktemp -d)
PACKAGE_SOURCE="${SOURCE_TMP}/shenzhuo_ipk"

cleanup() {
    rm -rf "${STAGING_DIR}"
    rm -rf "${SOURCE_TMP}"
    [ -z "${TOOL_TMP}" ] || rm -f "${TOOL_TMP}"
}
trap cleanup EXIT

"${ROOT_DIR}/scripts/verify.sh"

find_fnpack() {
    local machine candidate
    machine=$(uname -m)
    case "${machine}" in
        x86_64|amd64) machine=amd64 ;;
        aarch64|arm64) machine=arm64 ;;
        *) printf 'Unsupported build-host architecture: %s\n' "${machine}" >&2; return 1 ;;
    esac
    if [ -n "${FNPACK:-}" ]; then printf '%s\n' "${FNPACK}"; return; fi
    for candidate in "${ROOT_DIR}/../buildbot/fnpack/fnpack-1.2.1-linux-${machine}" "${ROOT_DIR}/../fnpack/fnpack-1.2.1-linux-${machine}" "${ROOT_DIR}/../fnpack-1.2.1-linux-${machine}"; do
        if [ -f "${candidate}" ]; then printf '%s\n' "${candidate}"; return; fi
    done
    command -v fnpack 2>/dev/null || { printf 'fnpack was not found. Set FNPACK=/path/to/fnpack.\n' >&2; return 1; }
}

fnpack_source=$(find_fnpack)
[ -f "${fnpack_source}" ] || { printf 'fnpack does not exist: %s\n' "${fnpack_source}" >&2; exit 1; }
if [ -x "${fnpack_source}" ]; then
    fnpack_bin="${fnpack_source}"
else
    TOOL_TMP=$(mktemp)
    install -m 0755 "${fnpack_source}" "${TOOL_TMP}"
    fnpack_bin="${TOOL_TMP}"
fi

mkdir -p "${OUTPUT_DIR}"
mkdir -p "${PACKAGE_SOURCE}"
cp -a "${ROOT_DIR}/." "${PACKAGE_SOURCE}/"
rm -rf "${PACKAGE_SOURCE}/dist" "${PACKAGE_SOURCE}/.git"
sed -i "s/^version=.*/version=${VERSION}/" "${PACKAGE_SOURCE}/manifest"
sed -i "s/^changelog=.*/changelog=自动构建，内置客户端 ${VERSION}。/" "${PACKAGE_SOURCE}/manifest"
(cd "${STAGING_DIR}" && "${fnpack_bin}" build --directory "${PACKAGE_SOURCE}")
mapfile -t built_packages < <(find "${STAGING_DIR}" -maxdepth 1 -type f -name '*.fpk' -print)
[ "${#built_packages[@]}" -eq 1 ] || { printf 'Expected one FPK output, found %s.\n' "${#built_packages[@]}" >&2; exit 1; }
install -m 0644 "${built_packages[0]}" "${OUTPUT_DIR}/${PACKAGE_NAME}"
sha256sum "${OUTPUT_DIR}/${PACKAGE_NAME}" >"${OUTPUT_DIR}/${PACKAGE_NAME}.sha256"
printf 'Built: %s\n' "${OUTPUT_DIR}/${PACKAGE_NAME}"
