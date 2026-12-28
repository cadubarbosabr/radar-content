#!/bin/bash
# Entrega no site um instalador já commitado e enviado ao GitHub, e mostra o resultado.
# Uso: entregar.sh harness/instalar-revisao.sh
set -eu
cd "$(git rev-parse --show-toplevel)"
A="$1"; W=repos/cadubarbosabr/radar-scheduler/actions
git diff --quiet HEAD -- "$A" || { echo "PAROU: $A tem mudança sem commit."; exit 1; }
C=$(git log -1 --format=%H -- "$A"); S=$(git show "$C:$A" | sha256sum | cut -d' ' -f1)
git branch -r --contains "$C" | grep -q . || { echo "PAROU: o commit ainda não foi enviado."; exit 1; }
ult() { gh api "$W/workflows/entregar.yml/runs?per_page=1" --jq '.workflow_runs[0]|"\(.id) \(.status) \(.conclusion)"'; }
V=$(ult)
gh api -X POST "$W/workflows/entregar.yml/dispatches" -f ref=main -f 'inputs[modo]=instalar' -f "inputs[arquivo]=$A" -f "inputs[commit]=$C" -f "inputs[sha256]=$S"
X=""; for _ in $(seq 60); do sleep 4; X=$(ult); [ "${X%% *}" != "${V%% *}" ] && [[ $X == *completed* ]] && break; done
[ "${X%% *}" != "${V%% *}" ] || { echo "PAROU: o GitHub não iniciou a entrega."; exit 1; }
gh api "$W/jobs/$(gh api "$W/runs/${X%% *}/jobs" --jq '.jobs[0].id')/logs" | sed -E 's/^[0-9T:.Z-]+ //' | grep -E '^(PRONTO|PAROU|ERRO|Backup)'
[[ $X == *success* ]]
