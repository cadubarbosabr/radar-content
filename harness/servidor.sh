#!/bin/bash
# Roda um script no servidor e mostra a saída. Uso: servidor.sh SCRIPT [VAR=valor ...]
# Servidor, porta, usuário, impressão digital e chave vêm do ambiente do workflow.
set -euo pipefail
umask 077; mkdir -p ~/.ssh; K="$(mktemp)"; H="$(mktemp)"; trap 'rm -f "$K" "$H"' EXIT
for i in 1 2 3 4 5 6; do ssh-keyscan -T 15 -p "$PORTA" -t ed25519 "$SERVIDOR" > "$H" 2>/dev/null && [ -s "$H" ] && break; sleep $((i * 8)); done
[ "$(ssh-keygen -lf "$H" | awk '{print $2}')" = "$IMPRESSAO" ] || { echo "ERRO: o servidor não respondeu ou a identidade dele mudou."; exit 1; }
printf '%s\n' "$CHAVE" | tr -d '\r' > "$K"
S="$1"; shift; for v in "$@"; do [[ $v =~ ^[A-Z]+=[A-Za-z0-9_-]*$ ]] || { echo "ERRO: valor inválido."; exit 1; }; done
SSH=(ssh -p "$PORTA" -i "$K" -o UserKnownHostsFile="$H" -o BatchMode=yes -o IdentitiesOnly=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=20 -o ServerAliveInterval=15 "$USUARIO@$SERVIDOR")
D="radar-$GITHUB_RUN_ID-$RANDOM.sh"
"${SSH[@]}" "cat > $D" < "$S"
"${SSH[@]}" "$* bash $D; r=\$?; rm -f $D; exit \$r" 2>&1
