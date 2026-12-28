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
#PACOTE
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
