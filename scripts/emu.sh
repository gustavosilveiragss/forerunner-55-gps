#!/usr/bin/env bash
# Emulador do relogio: roda o app no simulador do Connect IQ com um GPS de mentira (partida fria, sinal que oscila,
# tunel, desvio da rota, largada do meio da rota) e confere o diario. Fotos da tela em watch/out/emu/vaga<N>/ e o
# diario em diario.txt.
# Uso: scripts/emu.sh [arquivo.gpx] [roteiro ...]   Sem GPX reaproveita a rota da ultima vez. Roteiros de 1 a 10 (sem
#      numeros roda todos). Os de 1 a 5 usam as vagas 1 a 5 e os de 6 a 9 as vagas 1 a 4, com outro conjunto de roteiros.
#      scripts/emu.sh --janela                   Abre o simulador na sua tela para voce usar os botoes com o mouse.
set -euo pipefail
cd "$(dirname "$0")/.."

window=0
if [ "${1:-}" = --janela ]; then
    window=1
    shift
fi

seed=watch/emu/generated/EmuRoute.mc
key=${CIQ_KEY:-$HOME/.Garmin/developer_key.der}
out=watch/out/emu
mkdir -p "$out" watch/emu/generated

if [ "${1:-}" != "" ] && [[ "$1" == *.gpx ]]; then
    # O esbuild já vem instalado junto do vite.
    npx esbuild scripts/emu/routeSeed.ts --bundle --platform=node --format=esm --outfile="$out/routeSeed.mjs" --log-level=warning
    node "$out/routeSeed.mjs" "$1" "$seed"
    shift
fi
[ -f "$seed" ] || { echo "sem rota de emulacao: rode scripts/emu.sh <arquivo.gpx>"; exit 1; }

# O conjunto de roteiros vem de um arquivo gerado: 0 para os roteiros 1 a 5 e 5 para os 6 a 9.
build_set() {
    printf '// gerado por scripts/emu.sh. Nao editar.\nmodule EmuSet {\n    const OFFSET = %s;\n}\n' "$1" > watch/emu/generated/EmuSet.mc
    scripts/ciq.sh monkeyc -d fr55 -f watch/emu.jungle -y "$key" -w -l 3 -o "$out/emu.prg"
}

if [ "$window" = 1 ]; then
    box=${CIQ_TOOLBOX:-ciq-u}
    sdk=$(cat "$HOME/.Garmin/ConnectIQ/current-sdk.cfg")
    pgrep -x simulator >/dev/null && { echo "ja ha um simulador aberto: feche-o antes"; exit 1; }
    build_set 0
    inbox=(toolbox run -c "$box" env LIBGL_ALWAYS_SOFTWARE=1 GDK_BACKEND=x11)
    "${inbox[@]}" "$sdk/bin/connectiq" >/dev/null 2>&1 &
    trap 'pkill -P $$ || true; pkill -x simulator || true' EXIT
    sleep 10
    echo "Simulador aberto. Escolha a vaga com UP/DOWN e START na janela. O diario aparece aqui. Ctrl+C encerra."
    "${inbox[@]}" "$sdk/bin/monkeydo" "$out/emu.prg" fr55
    exit 0
fi

ids=("$@")
[ "${#ids[@]}" -gt 0 ] || ids=(1 2 3 4 5 6 7 8 9 10)
failed=0
built=-1
for id in "${ids[@]}"; do
    offset=0
    [ "$id" -gt 5 ] && [ "$id" -lt 10 ] && offset=5
    if [ "$offset" != "$built" ]; then
        build_set "$offset"
        built=$offset
    fi
    echo "== roteiro $id"
    mkdir -p "$out/vaga$id"
    toolbox run -c "${CIQ_TOOLBOX:-ciq-u}" timeout 300 python3 scripts/emu/driver.py "$out/emu.prg" "$out/vaga$id" "$id" || failed=1
done

[ "$failed" = 0 ] && echo "emulacao ok" || { echo "emulacao com falhas"; exit 1; }
