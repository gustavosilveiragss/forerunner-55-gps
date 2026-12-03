#!/usr/bin/env bash
# Lista as pedaladas gravadas no servidor ou imprime o log de uma. O token vem de .env.local e não é impresso.
# Uso: scripts/fetch-log.sh            lista as pedaladas, da mais recente para a mais antiga
#      scripts/fetch-log.sh <pedalada> imprime o log inteiro
#      scripts/fetch-log.sh ultima     imprime o log da pedalada mais recente
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
url="${BIKE_GPS_URL:-https://bike.marmota.dev.br}"
token="$(sed -n 's/^BIKE_GPS_TOKEN=//p' "$root/.env.local")"
[ -n "$token" ] || { echo "BIKE_GPS_TOKEN ausente em .env.local" >&2; exit 1; }

# O cabeçalho vai por stdin para o token não aparecer na lista de processos.
get() {
    printf 'header = "Authorization: Bearer %s"\n' "$token" | curl -sS --fail-with-body --config - "$url$1"
}

if [ "$#" -eq 0 ]; then
    get /api/logs
    echo
    exit 0
fi

ride="$1"
if [ "$ride" = "ultima" ]; then
    ride="$(get /api/logs | python3 -c 'import json,sys; rides=json.load(sys.stdin)["rides"]; print(rides[0]["ride"] if rides else "")')"
    [ -n "$ride" ] || { echo "nenhuma pedalada no servidor" >&2; exit 1; }
fi

[[ "$ride" =~ ^[0-9a-z]{4,16}$ ]] || { echo "pedalada invalida" >&2; exit 1; }
get "/api/logs/$ride"
