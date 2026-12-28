#!/bin/bash
# Melhora a tradução e as fontes brasileiras do Radar e conserta os textos já publicados.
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
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/textos.json" ] || parar "o arquivo chegou incompleto."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK/scripts" "$BK/posts" && cp -p "$CRON" "$BK/scripts/" || parar "o backup falhou."

if grep -q radar_fix_terms "$CRON"; then
  echo "O coletor já estava atualizado."
else
  grep -q radar_is_brazil "$CRON" || parar "falta a correção do Brasil neste coletor."
  php "$T/corrigir-traducao.php" "$CRON" "$NOVO" || parar "o coletor mudou desde a cópia usada na correção."
  php -l "$NOVO" >/dev/null || parar "a versão corrigida tem erro."
  echo "Simulando uma coleta, sem publicar (até 1 minuto)..."
  timeout 115 php "$NOVO" --dry-run --max=10 > "$SAIDA" 2>&1 || { tail -5 "$SAIDA"; parar "a simulação falhou."; }
  grep -E 'Coleta paralela|Publicaria|ADIADO' "$SAIDA" | sed -E 's/^\[[^]]*\] //; s/ \| thumb=.*//'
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
N=$(php "$T/corrigir-textos.php" "$SITE/posts" "$T/textos.json" "$BK/posts") || desfazer "o conserto dos textos falhou."
echo "Notícias consertadas: $N"
indice || desfazer "o índice de notícias não pôde ser refeito."
sleep "${ESPERA:-3}"
p=$(curl -sL -m 25 -w '\n%{http_code}' "$URL/noticia/x-68216d27?r=$RANDOM"); c=${p##*$'\n'}
[ "$c" = 200 ] || desfazer "a notícia de teste respondeu $c."
case "$p" in *"Roubos de criptomoedas pela Coreia do Norte"*) ;; *) echo "Aviso: a página ainda mostra o texto antigo; pode levar alguns minutos.";; esac
c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM"); [ "$c" = 200 ] || desfazer "a página inicial respondeu $c."
echo "PRONTO: tradução, fontes brasileiras e textos atualizados."
exit 0
#PACOTE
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
