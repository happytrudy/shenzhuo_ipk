#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BINARY="${ROOT_DIR}/app/bin/shenzhuo"
VERSION=$("${ROOT_DIR}/scripts/version.sh")

required_files=(manifest ICON.PNG ICON_256.PNG config/privilege config/resource cmd/main wizard/install wizard/config app/bin/shenzhuo SHA256SUMS)
for path in "${required_files[@]}"; do
    [ -f "${ROOT_DIR}/${path}" ] || { printf 'Missing required file: %s\n' "${path}" >&2; exit 1; }
done
[ -x "${BINARY}" ] || { printf 'Binary is not executable: %s\n' "${BINARY}" >&2; exit 1; }

binary_info=$(file -b "${BINARY}")
case "${binary_info}" in
    *ELF*64-bit*x86-64*statically\ linked*) ;;
    *) printf 'Expected a statically linked x86-64 ELF, got: %s\n' "${binary_info}" >&2; exit 1 ;;
esac

(cd "${ROOT_DIR}" && sha256sum --check SHA256SUMS)
for script in "${ROOT_DIR}"/cmd/* "${ROOT_DIR}"/scripts/*.sh; do bash -n "${script}"; done

json_files=("${ROOT_DIR}/config/privilege" "${ROOT_DIR}/config/resource" "${ROOT_DIR}/wizard/install" "${ROOT_DIR}/wizard/config")
if command -v jq >/dev/null 2>&1; then
    for json_file in "${json_files[@]}"; do jq empty "${json_file}"; done
elif command -v python3 >/dev/null 2>&1; then
    for json_file in "${json_files[@]}"; do python3 -m json.tool "${json_file}" >/dev/null; done
else
    printf 'Neither jq nor python3 is available; JSON syntax validation skipped.\n' >&2
fi

printf 'Verification passed: shenzhuo %s, x86-64, static ELF.\n' "${VERSION}"
