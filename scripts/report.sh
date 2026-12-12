#!/usr/bin/env bash
# Menjalankan kumpulan flow dan menghasilkan laporan JUnit + ringkasan Markdown.
#
# Pakai:
#   ./scripts/report.sh                    # seluruh suite di scripts/suite.txt
#   ./scripts/report.sh flows/chat         # folder tertentu
#   ./scripts/report.sh flows/state/claim.yaml
set -euo pipefail
cd "$(dirname "$0")/.."
if ! command -v maestro >/dev/null 2>&1 && [[ -x "$HOME/.maestro/bin/maestro" ]]; then
  export PATH="$HOME/.maestro/bin:$PATH"
fi
[[ -f .env ]] && { set -a; source .env; set +a; }

mkdir -p reports
STAMP=$(date +%Y%m%d-%H%M%S)
JUNIT="reports/junit-$STAMP.xml"

TARGETS=("$@")
if [[ ${#TARGETS[@]} -eq 0 ]]; then
  [[ -f scripts/suite.txt ]] || { echo "scripts/suite.txt tidak ada"; exit 1; }
  mapfile -t TARGETS < <(grep -v '^\s*#' scripts/suite.txt | grep -v '^\s*$')
fi

TICKET_QUERY="${TICKET_QUERY:-}"
if [[ -z "$TICKET_QUERY" && -f .seed/latest.json ]]; then
  TICKET_QUERY=$(python3 -c "import json;print(json.load(open('.seed/latest.json'))['titles'][0])" 2>/dev/null || true)
fi

export MAESTRO_USER_EMAIL="${MAESTRO_USER_EMAIL:-${MAESTRO_EMAIL:-}}"
export MAESTRO_USER_PASSWORD="${MAESTRO_USER_PASSWORD:-${MAESTRO_PASSWORD:-}}"

UDID_ARGS=()
[[ -n "${TIXDESK_UDID:-}" ]] && UDID_ARGS=(--udid "$TIXDESK_UDID")

set +e
maestro test "${TARGETS[@]}" \
  --format JUNIT --output "$JUNIT" \
  -e TICKET_QUERY="$TICKET_QUERY" \
  "${UDID_ARGS[@]}"
STATUS=$?
set -e

python3 scripts/summary.py "$JUNIT" "reports/summary-$STAMP.md"
echo "JUnit:   $JUNIT"
echo "Ringkas: reports/summary-$STAMP.md"
exit $STATUS
