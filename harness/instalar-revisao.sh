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
ACgAAA==
