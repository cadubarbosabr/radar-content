#!/bin/bash
# Gera o instalar-revisao.sh só se a revisão passar no validador. Uso: montar.sh REVISAO.json
set -eu
D="$(cd "$(dirname "$0")" && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
python3 "$D/validar.py" "$1"
cp "$1" "$T/revisao.json"; cp "$D/aplicar.php" "$T/"
{ cat "$D/instalador-base.sh"; echo '#PACOTE'; tar czf - --owner=0 --group=0 -C "$T" aplicar.php revisao.json | base64 -w 76; } > "$D/../instalar-revisao.sh"
bash -n "$D/../instalar-revisao.sh"; echo "Montado: harness/instalar-revisao.sh"
