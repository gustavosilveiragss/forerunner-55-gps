#!/usr/bin/env bash
# Roda os testes (:test) de um .prg compilado com -t. Uso: sim-test.sh <prg> <dispositivo>
# Reusa o simulador aberto. Se nao houver, sobe um e encerra ao fim.
set -euo pipefail
prg=${1:?uso: sim-test.sh <prg> <dispositivo>}
device=${2:?uso: sim-test.sh <prg> <dispositivo>}
here=$(dirname "$0")
max_attempts=30
test_timeout=60
log=$(mktemp)
sim_log=$(mktemp)
trap 'rm -f "$log" "$sim_log"' EXIT

if ! pgrep -x simulator >/dev/null; then
    "$here/ciq.sh" --headless connectiq >"$sim_log" 2>&1 &
    trap 'pkill -x simulator || true; rm -f "$log" "$sim_log"' EXIT
fi

# O simulador leva alguns segundos para aceitar conexao: repete ate o monkeydo chegar a rodar os testes.
# O monkeydo sai com 1 mesmo quando tudo passa, entao o resultado vem do texto. Zero testes reprova.
for _ in $(seq "$max_attempts"); do
    timeout "$test_timeout" "$here/ciq.sh" monkeydo "$prg" "$device" -t >"$log" 2>&1 || true
    grep -q '^Ran [0-9]* test' "$log" && break
    sleep 1
done

grep -q '^Ran [0-9]* test' "$log" || { tail -n 5 "$log" "$sim_log"; echo "simulador nao rodou os testes"; exit 1; }
grep -vE '^(PASS|-+|=+|Executing test .*|RESULTS|Test: .*|)$' "$log" | tail -20
grep -qE '^PASSED \(passed=[1-9][0-9]*, failed=0, errors=0\)' "$log"
