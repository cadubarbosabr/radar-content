#!/bin/bash
# Só lê: diz se o servidor pode ser o relógio do Radar. Não grava nem mostra comandos agendados, que podem ter senha.
set -u
echo "hora: $(date '+%F %T %Z')"
for c in crontab curl php git ssh-keygen; do command -v "$c" >/dev/null && echo "tem $c" || echo "falta $c"; done
S=$(crontab -l 2>&1); R=$?
if [ "$R" = 0 ]; then echo "crontab: responde, $(printf '%s\n' "$S" | grep -cE '^[^#[:space:]]') tarefas, $(printf '%s\n' "$S" | grep -c radar) do radar"
elif printf '%s' "$S" | grep -qi 'no crontab'; then echo "crontab: responde, vazio"
else echo "crontab: não permitido (código $R)"; fi
echo "github: $(curl -s -m 15 -o /dev/null -w '%{http_code}' https://api.github.com/zen)"
echo "PRONTO: leitura feita, nada foi alterado."
