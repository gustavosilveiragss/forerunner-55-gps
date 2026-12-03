#!/usr/bin/env bash
# Gera watch/generated/ServerConfig.mc com a URL do Worker e o token de .env.local. O arquivo fica fora do git.
# O token só serve ao relógio. O site entra por um código de seis símbolos que o relógio mostra (item "Código do site").
# Sem token o arquivo leva um valor de preenchimento e o app sai com "token recusado" ao sincronizar.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
url="${BIKE_GPS_URL:-https://bike.marmota.dev.br}"
token=""

if [ -f "$root/.env.local" ]; then
    token="$(sed -n 's/^BIKE_GPS_TOKEN=//p' "$root/.env.local")"
fi

if [ -z "$token" ]; then
    token="$(printf '%064d' 0)"
    echo "aviso: BIKE_GPS_TOKEN ausente em .env.local, usando valor de preenchimento" >&2
fi

[[ "$token" =~ ^[A-Za-z0-9_-]{32,128}$ ]] || { echo "BIKE_GPS_TOKEN em formato invalido" >&2; exit 1; }
[[ "$url" =~ ^https://[A-Za-z0-9.-]+$ ]] || { echo "BIKE_GPS_URL deve ser https://host" >&2; exit 1; }

mkdir -p "$root/watch/generated"
cat >"$root/watch/generated/ServerConfig.mc" <<MONKEYC
// gerado por scripts/gen-config.sh. Não editar.
import Toybox.Lang;

module ServerConfig {
    const BASE_URL = "$url";
    const TOKEN = "$token";
}
MONKEYC
