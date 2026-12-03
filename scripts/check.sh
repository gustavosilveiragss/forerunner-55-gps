#!/usr/bin/env bash
# Gate unico: formato, lint, build Monkey C (tipagem estrita) com orcamento do .prg, testes no simulador,
# tsc, eslint, testes e build do site, e validacao do bundle do Worker.
set -euo pipefail
cd "$(dirname "$0")/.."

[ -d node_modules ] || npm ci --silent
npx prettier --check --ignore-path .gitignore --ignore-path .prettierignore --ignore-path .git/info/exclude "**/*.{mc,ts,tsx,js,css,html,json}" --log-level warn
python3 scripts/lint.py

# Todo aviso do monkeyc reprova. O dispositivo vem do primeiro <iq:product> do manifest.
device=$(sed -n 's/.*<iq:product id="\([^"]*\)".*/\1/p' watch/manifest.xml | head -1)
key=${CIQ_KEY:-$HOME/.Garmin/developer_key.der}
mkdir -p watch/out
scripts/gen-config.sh
build() {
    local log
    log=$(scripts/ciq.sh monkeyc -d "$device" -f "${jungle:-watch/monkey.jungle}" -y "$key" -w -l 3 "$@" 2>&1) || { echo "$log"; exit 1; }
    ! grep -qE '^(WARNING|ERROR)' <<<"$log" || { echo "$log"; exit 1; }
}
build -r -o watch/out/app.prg

# Orcamento em bytes: crescer reprova; UPDATE_SIZE=1 regrava.
baseline=scripts/size-baseline.txt
prg_bytes=$(stat -c %s watch/out/app.prg)
if [ "${UPDATE_SIZE:-0}" = 1 ] || [ ! -f "$baseline" ]; then
    printf 'prg_bytes=%s\n' "$prg_bytes" >"$baseline"
    echo "baseline de tamanho gravado: prg $prg_bytes B"
else
    base_prg=$(sed -n 's/^prg_bytes=//p' "$baseline")
    [ "$prg_bytes" -le "$base_prg" ] || { echo "prg subiu: $prg_bytes B contra $base_prg B"; exit 1; }
    echo "prg $prg_bytes B (baseline $base_prg B)"
fi

build -o watch/out/test.prg -t

# A compilacao de emulacao (scripts/emu.sh) so apodrece se ninguem a compila. Roda quando ha rota semeada.
if [ -f watch/emu/generated/EmuRoute.mc ] && [ -f watch/emu/generated/EmuSet.mc ]; then
    mkdir -p watch/out/emu
    jungle=watch/emu.jungle build -o watch/out/emu/emu.prg
fi
scripts/sim-test.sh watch/out/test.prg "$device"

for project in site worker; do
    [ ! -d "$project" ] || npx tsc --noEmit -p "$project"
done
npx eslint . --max-warnings 0
npm test --silent
npm run build --silent >/dev/null
[ ! -f worker/wrangler.toml ] || (cd worker && npx wrangler deploy --dry-run --outdir dist >/dev/null)
echo "check ok"
