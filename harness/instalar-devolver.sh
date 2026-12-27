#!/bin/bash
# Devolve à fila um rascunho separado por engano. Não publica nada.
set -u
RAS="${RAS:-$HOME/domains/radar.cadubarbosa.com.br/rascunhos}"
ID=55da50c1
for f in "$RAS"/descartados/20*.md; do
  b=$(basename "$f"); [ "$(printf %s "$b" | md5sum | cut -c1-8)" = "$ID" ] || continue
  mv -n "$f" "$RAS/$b" && { echo "PRONTO: $ID voltou para a fila."; exit 0; }
done
echo "PAROU: não achei $ID entre os separados."; exit 1
