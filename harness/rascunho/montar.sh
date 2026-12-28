#!/bin/bash
# Gera o instalar-publicacao.sh só se o tratamento passar no validador. Uso: montar.sh TRATAMENTO.json PASTA_RASCUNHOS
set -eu
D="$(cd "$(dirname "$0")" && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
S="${SAIDA:-$D/../instalar-publicacao.sh}"
python3 "$D/validar.py" "$1" "$2"
cp "$1" "$T/tratamento.json"; cp "$D/publicar.php" "$T/"
{ cat "$D/instalador-base.sh"; echo '#PACOTE'; tar czf - --owner=0 --group=0 -C "$T" publicar.php tratamento.json | base64 -w 76; } > "$S"
bash -n "$S"; echo "Montado: $S"
