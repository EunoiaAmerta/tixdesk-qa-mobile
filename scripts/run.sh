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

# Nama kanonik. Nama lama (MAESTRO_EMAIL/PASSWORD) tetap diterima.
export MAESTRO_USER_EMAIL="${MAESTRO_USER_EMAIL:-${MAESTRO_EMAIL:-}}"
export MAESTRO_USER_PASSWORD="${MAESTRO_USER_PASSWORD:-${MAESTRO_PASSWORD:-}}"

flow="${1:-flows/auth/login-success.yaml}"
shift || true

# Pintasan: `./scripts/run.sh seed --count 3` menjalankan seeder API, bukan Maestro.
if [[ "$flow" == "seed" ]]; then
  exec python3 scripts/seed.py "$@"
fi

# Judul tiket: pakai seed terakhir bila ada, kalau tidak buat judul baru.
if [[ -z "${TICKET_QUERY:-}" && -f .seed/latest.json ]]; then
  TICKET_QUERY=$(python3 -c "import json;print(json.load(open('.seed/latest.json'))['titles'][0])" 2>/dev/null || true)
fi
export TICKET_QUERY="${TICKET_QUERY:-MOB-QA-$(date +%s)}"

# Flow negatif memakai kredensial palsu, jadi tidak perlu akun sungguhan.
# Flow lain wajib punya keduanya agar tidak gagal di tengah jalan.
case "$flow" in
  *login-failure*)
    export MAESTRO_USER_EMAIL="${MAESTRO_USER_EMAIL:-qa.flow@example.com}"
    export MAESTRO_USER_PASSWORD="${MAESTRO_USER_PASSWORD:-dummy}"
    ;;
  *)
    : "${MAESTRO_USER_EMAIL:?MAESTRO_USER_EMAIL belum diset (export atau isi .env)}"
    : "${MAESTRO_USER_PASSWORD:?MAESTRO_USER_PASSWORD belum diset (export atau isi .env)}"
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
# Cegah layar terkunci di tengah flow: stay-on saat tercolok USB + timeout panjang.
if command -v adb >/dev/null 2>&1; then
  adb shell svc power stayon usb >/dev/null 2>&1 || true
  adb shell wm dismiss-keyguard >/dev/null 2>&1 || true
  adb shell settings put system screen_off_timeout 1800000 >/dev/null 2>&1 || true
  # Samsung/Android bisa membekukan aplikasi di latar; kecualikan dari optimasi baterai.
  adb shell dumpsys deviceidle whitelist +com.tixdesk.app >/dev/null 2>&1 || true
fi

# Jika ada perangkat ADB nirkabel (serial berisi ':'), pakai itu — kabel USB
# terbukti sering terputus di tengah flow.
UDID_ARGS=()
if [[ -n "${TIXDESK_UDID:-}" ]]; then
  UDID_ARGS=(--udid "$TIXDESK_UDID")
  echo "[run] memakai perangkat pilihan TIXDESK_UDID=$TIXDESK_UDID"
elif command -v adb >/dev/null 2>&1; then
  net_device=$(adb devices | awk '$2 == "device" && $1 ~ /:/ {print $1; exit}')
  if [[ -n "${net_device:-}" ]]; then
    UDID_ARGS=(--udid "$net_device")
    echo "[run] memakai perangkat nirkabel $net_device"
  fi
fi

exec maestro test "$flow" -e TICKET_QUERY="$TICKET_QUERY" "${UDID_ARGS[@]}" "$@"
