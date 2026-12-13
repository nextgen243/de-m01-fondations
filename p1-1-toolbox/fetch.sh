#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RUN_DATE="${1:-$(date +%F)}"
URL="${URL:-https://api.frankfurter.dev/v1/latest?from=USD}"
OUT_DIR="$SCRIPT_DIR/data/raw/$RUN_DATE"
LOG="$SCRIPT_DIR/logs/fetch.log"

mkdir -p "$OUT_DIR" "$(dirname "$LOG")"

log() { echo "$(date -Iseconds) $1 $2" | tee -a "$LOG"; }
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT

# -L : suit la redirection 301 vers api.frankfurter.dev
if ! curl -fsSL --retry 3 --max-time 30 "$URL" -o "$TMP"; then
    log ERROR "téléchargement échoué: $URL"; exit 1
fi

if [[ ! -s "$TMP" ]]; then
    log ERROR "fichier vide"; exit 2
fi

if ! jq -e '.rates | length > 0' "$TMP" > /dev/null 2>&1; then
    log ERROR "JSON invalide — extrait: $(head -c 200 "$TMP" | tr '\n' ' ')"
    exit 3
fi

mv "$TMP" "$OUT_DIR/rates.json"

# écrasement = idempotence pour la date
log INFO "ok $RUN_DATE $(jq '.rates | length' "$OUT_DIR/rates.json") devises"