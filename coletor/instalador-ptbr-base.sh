#!/bin/bash
# Passa as traduções do Radar para o português do Brasil, nas próximas coletas e no que já foi publicado.
# Faz backup, simula uma coleta sem publicar e só então troca os arquivos.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
CRON="$SITE/scripts/radar-cron.php"
NOVO="$SITE/scripts/radar-cron-novo-$$.php"
T="$(mktemp -d)"; SAIDA="$T/saida"
trap 'rm -rf "$T" "$NOVO"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
[ -f "$CRON" ] && [ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/textos-ptbr.json" ] || parar "o arquivo chegou incompleto."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK/scripts" "$BK/posts" && cp -p "$CRON" "$BK/scripts/" || parar "o backup falhou."

if grep -q "function radar_pt_br" "$CRON"; then
  echo "O coletor já estava atualizado."
else
  grep -q radar_topic_repeated "$CRON" || parar "falta a correção das repetições neste coletor."
  php "$T/corrigir-ptbr.php" "$CRON" "$NOVO" || parar "o coletor mudou desde a cópia usada na correção."
  php -l "$NOVO" >/dev/null || parar "a versão corrigida tem erro."
  echo "Simulando uma coleta, sem publicar (até 1 minuto)..."
  timeout 115 php "$NOVO" --dry-run --max=10 > "$SAIDA" 2>&1 || { tail -5 "$SAIDA"; parar "a simulação falhou."; }
  grep -E 'Coleta paralela|Publicaria|ADIADO|REPETIDA|Nenhum sinal' "$SAIDA" | sed -E 's/^\[[^]]*\] //; s/ \| thumb=.*//'
  grep -qE 'PHP (Fatal|Parse|Warning)|Fatal error|Warning:' "$SAIDA" && { grep -E 'Fatal|Parse|Warning' "$SAIDA" | head -3; parar "a simulação mostrou erro."; }
  grep -q 'Coleta paralela finalizada: [5-9][0-9] fontes OK' "$SAIDA" || parar "poucas fontes responderam na simulação."
  chmod --reference="$CRON" "$NOVO" 2>/dev/null || chmod 644 "$NOVO"
  mv -f "$NOVO" "$CRON" || parar "não consegui trocar o coletor."
fi
echo "Backup: $BK"

desfazer() {
  cp -p "$BK/scripts/radar-cron.php" "$CRON"
  for f in "$BK"/posts/*.md; do [ -f "$f" ] && cp -p "$f" "$SITE/posts/"; done
  indice
  echo "PAROU: $1 O site voltou ao que era."; exit 1
}
indice() {
  [ -f "$SITE/scripts/radar-index.php" ] || return 0
  php -r 'require $argv[1] . "/scripts/radar-index.php"; radar_build_posts_index($argv[1]);' "$SITE" >/dev/null 2>"$T/indice" && ! grep -qE 'Fatal|Parse' "$T/indice"
}
N=$(php "$T/corrigir-textos.php" "$SITE/posts" "$T/textos-ptbr.json" "$BK/posts") || desfazer "o conserto dos títulos falhou."
M=$(php "$T/corrigir-posts-ptbr.php" "$SITE/posts" "$BK/posts") || desfazer "o conserto dos textos falhou."
echo "Títulos refeitos: $N. Notícias passadas para o português do Brasil: $M"
indice || desfazer "o índice de notícias não pôde ser refeito."
sleep "${ESPERA:-3}"
p=$(curl -sL -m 25 -w '\n%{http_code}' "$URL/noticia/x-94da63ca?r=$RANDOM"); c=${p##*$'\n'}
[ "$c" = 200 ] || desfazer "a notícia de teste respondeu $c."
case "$p" in *"Países do Golfo enfrentam controle"*) ;; *) echo "Aviso: a página ainda mostra o texto antigo; pode levar alguns minutos.";; esac
c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM"); [ "$c" = 200 ] || desfazer "a página inicial respondeu $c."
echo "PRONTO: traduções em português do Brasil."
exit 0
