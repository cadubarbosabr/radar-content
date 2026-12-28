#!/bin/bash
# Põe no ar os rascunhos tratados e aprovados. Confere o site e desfaz tudo se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
RAS="$(dirname "$SITE")/rascunhos"
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
[ -d "$SITE/posts" ] && [ -d "$RAS" ] || parar "não achei o Radar ou os rascunhos."
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/tratamento.json" ] || parar "o arquivo chegou incompleto."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-publicacao"; mkdir -p "$BK" || parar "o backup falhou."
indice() {
  [ -f "$SITE/scripts/radar-index.php" ] || return 0
  php -r 'require $argv[1] . "/scripts/radar-index.php"; radar_build_posts_index($argv[1]);' "$SITE" >/dev/null 2>"$T/indice" && ! grep -qE 'Fatal|Parse' "$T/indice"
}
desfazer() {
  # Tira do ar só o que esta entrega criou e devolve os rascunhos
  if [ -f "$BK/novos.txt" ]; then
    while read -r f; do [ -n "$f" ] && rm -f "$SITE/posts/$f"; done < "$BK/novos.txt"
    for f in "$BK"/rascunhos/*.md; do [ -f "$f" ] && cp -p "$f" "$RAS/" && rm -f "$RAS/descartados/$(basename "$f")"; done
  fi
  indice; echo "PAROU: $1 O site voltou ao que era e os rascunhos continuam guardados."; exit 1
}
N=$(php "$T/publicar.php" "$SITE" "$T/tratamento.json" "$BK") || desfazer "não consegui publicar."
indice || desfazer "o índice de notícias não pôde ser refeito."
sleep "${ESPERA:-2}"
abre() { for _ in 1 2 3; do c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$1"); [ "$c" = 200 ] && return 0; sleep "${ESPERA:-2}"; done; return 1; }
for i in $(php -r 'foreach (json_decode(file_get_contents($argv[1]), true) as $r) if ($r["acao"] === "publicar") echo $r["id"], "\n";' "$T/tratamento.json"); do
  abre "$URL/noticia/x-$i?r=$RANDOM" || desfazer "a notícia $i respondeu $c."
done
abre "$URL/?r=$RANDOM" || desfazer "a página inicial respondeu $c."
echo "Backup: $BK"
echo "PRONTO: ${N% *} notícias publicadas, ${N#* } separadas."
exit 0
#PACOTE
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
KAAA
