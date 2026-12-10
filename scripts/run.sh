#!/usr/bin/env bash
# Menjalankan flow Maestro. Tidak menyimpan kredensial: nilai dibaca dari
# environment (MAESTRO_EMAIL / MAESTRO_PASSWORD) atau berkas .env (gitignored).
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

: "${MAESTRO_EMAIL:?MAESTRO_EMAIL belum diset}"
: "${MAESTRO_PASSWORD:?MAESTRO_PASSWORD belum diset}"

flow="${1:-flows/auth/login-success.yaml}"
shift || true
exec maestro test "$flow" "$@"
