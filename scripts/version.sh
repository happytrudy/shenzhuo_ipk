#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
BINARY="${ROOT_DIR}/app/bin/shenzhuo"

[ -x "${BINARY}" ] || { printf 'Binary is not executable: %s\n' "${BINARY}" >&2; exit 1; }
output=$("${BINARY}" 2>&1 || true)
version=$(printf '%s\n' "${output}" | sed -n 's/.*客户端版本:\([^[:space:]]*\).*/\1/p' | head -n 1)

if [[ ! "${version}" =~ ^[0-9]+(\.[0-9]+){1,3}([._+-][0-9A-Za-z.-]+)?$ ]]; then
    printf 'Could not extract a valid version from %s output.\n%s\n' "${BINARY}" "${output}" >&2
    exit 1
fi

printf '%s\n' "${version}"
