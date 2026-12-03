#!/usr/bin/env bash
# Roda uma ferramenta do SDK Connect IQ dentro do toolbox (o SDK so roda la). Uso: ciq.sh [--headless] <monkeyc|monkeydo|connectiq> args
# --headless poe o xvfb-run na frente quando o toolbox o tem, para o simulador nao abrir janela.
set -euo pipefail
box=${CIQ_TOOLBOX:-ciq-u}
sdk=$(cat "$HOME/.Garmin/ConnectIQ/current-sdk.cfg")
wrapper=()
if [ "${1:-}" = --headless ]; then
    shift
    toolbox run -c "$box" which xvfb-run >/dev/null 2>&1 && wrapper=(xvfb-run -a)
fi
tool=${1:?uso: ciq.sh [--headless] <monkeyc|monkeydo|connectiq> args}
shift
case "$tool" in
    monkeyc|monkeydo|connectiq) ;;
    *) echo "ferramenta invalida: $tool"; exit 1 ;;
esac
exec toolbox run -c "$box" "${wrapper[@]}" "$sdk/bin/$tool" "$@"
