#!/bin/bash
# Coleta até 10 rascunhos por vez, com até 20 na fila contando os que esperam a fonte, e devolve os rascunhos no log privado da entrega. Não publica nada.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
CRON="$SITE/scripts/radar-cron.php"; RAS="$(dirname "$SITE")/rascunhos"
[ -f "$CRON" ] || { echo "PAROU: não achei o coletor em $SITE."; exit 1; }
# Sem o modo rascunho, a coleta publicaria sem tratamento
grep -q 'function radar_known_posts' "$CRON" || { echo "PAROU: o coletor ainda não tem o modo rascunho. Nada foi coletado."; exit 1; }
ESPERANDO=$(ls "$RAS"/20*.md 2>/dev/null | wc -l); FALTAM=$(( ${FILA:-20} - ESPERANDO )); [ "$FALTAM" -gt "${MAX:-10}" ] && FALTAM=${MAX:-10}
if [ "$FALTAM" -gt 0 ]; then
timeout 200 php "$CRON" --max="$FALTAM" 2>&1 | sed -E 's/^\[[^]]*\] //; s/ \| thumb=.*//'
[ "${PIPESTATUS[0]}" = 0 ] || { echo "PAROU: a coleta falhou. Os rascunhos já guardados continuam no lugar."; exit 1; }
fi
cd "$RAS" 2>/dev/null || { echo "PRONTO: 0 rascunhos."; exit 0; }
L=$(ls 20*.md 2>/dev/null | sort -r | head -20)
[ -n "$L" ] && printf '%s\n' "$L" | tar czf - -T - | base64 -w 120 | sed 's/^/RASCUNHO:/'
# Títulos no ar nos últimos 5 dias, para barrar repetição
D=$(date -d '5 days ago' +%F)
for f in "$SITE"/posts/20*.md; do b=$(basename "$f"); [[ "${b:0:10}" < "$D" ]] || sed -nE '1,12s/^title: "(.*)"[[:space:]]*$/NOAR:\1/p' "$f"; done
echo "PRONTO: $(ls 20*.md 2>/dev/null | wc -l) rascunhos."
exit 0
