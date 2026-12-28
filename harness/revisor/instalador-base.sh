#!/bin/bash
# Leva ao Radar uma revisão aprovada. Faz backup, confere o site e desfaz tudo se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
[ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/revisao.json" ] || parar "o arquivo chegou incompleto."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-revisao"; mkdir -p "$BK/posts" || parar "o backup falhou."
indice() {
  [ -f "$SITE/scripts/radar-index.php" ] || return 0
  php -r 'require $argv[1] . "/scripts/radar-index.php"; radar_build_posts_index($argv[1]);' "$SITE" >/dev/null 2>"$T/indice" && ! grep -qE 'Fatal|Parse' "$T/indice"
}
desfazer() {
  for f in "$BK"/posts/*.md; do [ -f "$f" ] && cp -p "$f" "$SITE/posts/"; done
  indice; echo "PAROU: $1 O site voltou ao que era."; exit 1
}
N=$(php "$T/aplicar.php" "$SITE/posts" "$T/revisao.json" "$BK/posts") || desfazer "não consegui gravar a revisão."
indice || desfazer "o índice de notícias não pôde ser refeito."
sleep "${ESPERA:-2}"
for i in $(php -r 'foreach (json_decode(file_get_contents($argv[1]), true) as $r) echo $r["id"], "\n";' "$T/revisao.json"); do
  c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/noticia/x-$i?r=$RANDOM"); [ "$c" = 200 ] || desfazer "a notícia $i respondeu $c."
done
c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM"); [ "$c" = 200 ] || desfazer "a página inicial respondeu $c."
echo "Backup: $BK"
echo "PRONTO: $N notícias revisadas."
exit 0
