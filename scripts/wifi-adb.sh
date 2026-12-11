#!/usr/bin/env bash
# Helper ADB nirkabel (tanpa kabel setelah pairing).
#
# Pemakaian:
#   ./scripts/wifi-adb.sh status                 # lihat perangkat yang terhubung
#   ./scripts/wifi-adb.sh pair 192.168.0.105:37123 123456
#   ./scripts/wifi-adb.sh connect 192.168.0.105:41235
#   ./scripts/wifi-adb.sh auto                   # cari port dari mDNS lalu connect
#
# Cara paling tahan reboot: aktifkan "Wireless debugging" + "Pair device with
# pairing code" di HP, lalu `pair`. Nomor port pairing berbeda dari port debug.
set -u

ADB="${ADB:-adb}"

usage() {
  sed -n '2,12p' "$0"
}

detect_ip() {
  "$ADB" shell ip route 2>/dev/null | awk '/src/ {print $9; exit}'
}

case "${1:-status}" in
  status)
    "$ADB" devices -l
    ;;
  pair)
    if [ $# -lt 3 ]; then echo "Pemakaian: $0 pair <ip:port-pairing> <kode-6-digit>" >&2; exit 1; fi
    "$ADB" pair "$2" "$3"
    ;;
  connect)
    if [ $# -lt 2 ]; then echo "Pemakaian: $0 connect <ip:port-debug>" >&2; exit 1; fi
    "$ADB" connect "$2"
    "$ADB" devices
    ;;
  auto)
    ip="$(detect_ip)"
    if [ -z "$ip" ]; then echo "IP HP tidak terdeteksi; sambungkan sekali lewat kabel atau isi manual." >&2; exit 1; fi
    echo "Mencari port wireless debugging untuk $ip ..."
    services="$("$ADB" mdns services 2>/dev/null | grep -i "_adb-tls-connect" || true)"
    if [ -z "$services" ]; then
      echo "mDNS tidak menemukan port. Buka Developer options > Wireless debugging, lihat IP:port, lalu jalankan: $0 connect $ip:PORT" >&2
      exit 1
    fi
    port="$(printf '%s\n' "$services" | head -1 | awk '{print $NF}' | sed 's/.*://')"
    "$ADB" connect "$ip:$port"
    "$ADB" devices
    ;;
  *)
    usage
    exit 1
    ;;
esac
