#!/bin/bash
# Roda no servidor um instalador já enviado ao GitHub. Uso: rodar.sh harness/instalar-coleta.sh [PASTA_RASCUNHOS]
# Com a pasta, extrai nela os rascunhos que vieram no log. A pasta fica fora do repositório, que é público.
set -eu
cd "$(git rev-parse --show-toplevel)"
A="$1"; P="${2:-}"; W=repos/cadubarbosabr/radar-scheduler/actions
git diff --quiet HEAD -- "$A" || { echo "PAROU: $A tem mudança sem commit."; exit 1; }
C=$(git log -1 --format=%H -- "$A"); S=$(git show "$C:$A" | sha256sum | cut -d' ' -f1)
git branch -r --contains "$C" | grep -q . || { echo "PAROU: o commit ainda não foi enviado."; exit 1; }
ult() { gh api "$W/workflows/entregar.yml/runs?per_page=1" --jq '.workflow_runs[0]|"\(.id) \(.status) \(.conclusion)"'; }
V=$(ult)
gh api -X POST "$W/workflows/entregar.yml/dispatches" -f ref=main -f 'inputs[modo]=instalar' -f "inputs[arquivo]=$A" -f "inputs[commit]=$C" -f "inputs[sha256]=$S"
X=""; for _ in $(seq 100); do sleep 4; X=$(ult); [ "${X%% *}" != "${V%% *}" ] && [[ $X == *completed* ]] && break; done
[ "${X%% *}" != "${V%% *}" ] && [[ $X == *completed* ]] || { echo "PAROU: a execução não terminou a tempo. Conferir antes de repetir."; exit 1; }
L="$(mktemp)"; trap 'rm -f "$L"' EXIT
gh api "$W/jobs/$(gh api "$W/runs/${X%% *}/jobs" --jq '.jobs[0].id')/logs" | sed -E 's/^[0-9T:.Z-]+ //' > "$L"
grep -E '^(PRONTO|PAROU|ERRO|Backup|RASCUNHO \[|REPETIDA|ADIADO|Coleta paralela)' "$L" || true
if [ -n "$P" ] && grep -q '^RASCUNHO:' "$L"; then
  mkdir -p "$P"; rm -f "$P"/20*.md
  sed -n 's/^RASCUNHO://p' "$L" | base64 -d | tar xzf - -C "$P" --no-same-owner --wildcards '20*.md'
  sed -n 's/^NOAR://p' "$L" > "$P/no-ar.txt"
fi
[[ $X == *success* ]]
