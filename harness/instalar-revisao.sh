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
#PACOTE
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
