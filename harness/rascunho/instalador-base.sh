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
# A página precisa abrir e mostrar exatamente o título, o fato e o "Na prática" aprovados
confere() { php -r '
  $r = array_column(json_decode(file_get_contents($argv[1]), true), null, "id")[$argv[2]];
  $n = static fn(string $t): string => trim(preg_replace("/\\s+/u", " ", html_entity_decode(strip_tags($t), ENT_QUOTES | ENT_HTML5, "UTF-8")));
  $p = $n(stream_get_contents(STDIN));
  foreach (["titulo", "fato", "pratica"] as $c) if ($r[$c] !== "" && !str_contains($p, $n($r[$c]))) exit(1);' "$T/tratamento.json" "$1"; }
for i in $(php -r 'foreach (json_decode(file_get_contents($argv[1]), true) as $r) if ($r["acao"] === "publicar") echo $r["id"], "\n";' "$T/tratamento.json"); do
  abre "$URL/noticia/x-$i?r=$RANDOM" || desfazer "a notícia $i respondeu $c."
  curl -sL -m 25 "$URL/noticia/x-$i?r=$RANDOM" | confere "$i" || desfazer "a página da notícia $i não mostra o texto aprovado."
done
abre "$URL/?r=$RANDOM" || desfazer "a página inicial respondeu $c."
echo "Backup: $BK"
echo "PRONTO: ${N% *} notícias publicadas, ${N#* } separadas."
exit 0
