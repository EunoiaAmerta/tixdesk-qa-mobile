#!/usr/bin/env bash
# Menjalankan flow Maestro. Tidak menyimpan kredensial: nilai dibaca dari
# environment (MAESTRO_EMAIL / MAESTRO_PASSWORD) atau berkas .env (gitignored).
set -euo pipefail
cd "$(dirname "$0")/.."

# Maestro dipasang di ~/.maestro/bin dan belum tentu ada di PATH sesi non-login.
if ! command -v maestro >/dev/null 2>&1 && [[ -x "$HOME/.maestro/bin/maestro" ]]; then
  export PATH="$HOME/.maestro/bin:$PATH"
fi

if [[ -f .env ]]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

flow="${1:-flows/auth/login-success.yaml}"
shift || true

# Flow negatif memakai kredensial palsu, jadi tidak perlu akun sungguhan.
# Flow lain wajib punya keduanya agar tidak gagal di tengah jalan.
case "$flow" in
  *login-failure*)
    export MAESTRO_EMAIL="${MAESTRO_EMAIL:-qa.flow@example.com}"
    export MAESTRO_PASSWORD="${MAESTRO_PASSWORD:-dummy}"
    ;;
  *)
    : "${MAESTRO_EMAIL:?MAESTRO_EMAIL belum diset (export atau isi .env)}"
    : "${MAESTRO_PASSWORD:?MAESTRO_PASSWORD belum diset (export atau isi .env)}"
    ;;
esac

# Flow yang menyentuh peran agent butuh akun kedua: klaim, state machine, chat staf,
# dan flow yang sengaja berganti peran di satu perangkat.
case "$flow" in
  *agent*|*state/*|*chat/*)
    : "${MAESTRO_AGENT_EMAIL:?MAESTRO_AGENT_EMAIL belum diset (akun Agent di .env)}"
    : "${MAESTRO_AGENT_PASSWORD:?MAESTRO_AGENT_PASSWORD belum diset (akun Agent di .env)}"
    ;;
esac
exec maestro test "$flow" "$@"
