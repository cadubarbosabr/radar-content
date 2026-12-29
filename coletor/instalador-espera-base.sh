#!/bin/bash
# Rascunho em espera deixa de barrar a mesma notícia vinda de outro site.
# Confere a versão do coletor, roda a prova, simula uma coleta, faz backup e só então troca o arquivo.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
CRON="$SITE/scripts/radar-cron.php"; NOVO="$SITE/scripts/radar-cron-novo-$$.php"; VISTAS="$SITE/history/radar-seen.json"
ANTES=835b6de60dad28165077f43c1e416f5c3dcccacb61411f9f538eb361bbe4ac21
DEPOIS=d7566c801c361a1f74fef60fd2b6e24cee8cd5153aa9990bbbadd0091b685e03
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
T="$(mktemp -d)"; trap 'rm -rf "$T" "$NOVO"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
soma() { sha256sum "$1" | cut -d' ' -f1; }
[ -f "$CRON" ] && [ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
[ "$(soma "$CRON")" = "$DEPOIS" ] && { echo "PRONTO: a correção já estava instalada."; exit 0; }
[ "$(soma "$CRON")" = "$ANTES" ] || parar "o coletor no servidor não é a versão esperada."
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/casos.json" ] || parar "o arquivo chegou incompleto."
php "$T/corrigir-espera.php" "$CRON" "$NOVO" || parar "a correção não se aplica a este coletor."
[ "$(soma "$NOVO")" = "$DEPOIS" ] && php -l "$NOVO" >/dev/null || parar "a versão corrigida não é a que foi testada."
php "$T/rodar.php" "$NOVO" "$T/casos.json" || parar "a versão nova não passou na prova."
timeout 115 php "$NOVO" --dry-run --max=10 > "$T/saida" 2>&1 || { tail -5 "$T/saida"; parar "a simulação falhou."; }
grep -E 'PHP (Fatal|Parse|Warning)|Fatal error|Warning:' "$T/saida" && parar "a simulação mostrou erro."
grep -q 'Coleta paralela finalizada: [5-9][0-9] fontes OK' "$T/saida" || parar "poucas fontes responderam na simulação."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-espera"
mkdir -p "$BK" && cp -p "$CRON" "$BK/" && { [ ! -f "$VISTAS" ] || cp -p "$VISTAS" "$BK/"; } || parar "o backup falhou."
chmod --reference="$CRON" "$NOVO" 2>/dev/null || chmod 644 "$NOVO"
mv -f "$NOVO" "$CRON" || parar "não consegui trocar o coletor."
c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM")
[ "$c" = 200 ] || { cp -p "$BK/radar-cron.php" "$CRON"; echo "PAROU: a página inicial respondeu $c. O coletor voltou ao que era."; exit 1; }
# Libera a notícia do SSD no Canaltech, barrada em 29/12 por um rascunho que não foi ao ar
[ ! -f "$VISTAS" ] || php -r '
  $j = json_decode(file_get_contents($argv[1]), true); $n = 0;
  if (!isset($j["seen"]) || !is_array($j["seen"])) exit("Aviso: lista de vistas fora do formato; não mexi nela.\n");
  foreach (["c2c28dff736c40115a9103db9940dc3328adccb9", "fd8f308b3620e6233ebfb5f190b4155daa078ea3"] as $h) if (($j["seen"][$h] ?? "") === "repetida") { unset($j["seen"][$h]); $n++; }
  $t = $argv[1] . ".novo";
  if ($n && file_put_contents($t, json_encode($j, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . "\n")) rename($t, $argv[1]);
  echo "Notícia do SSD liberada: ", $n ? "sim" : "não estava barrada", "\n";' "$VISTAS"
echo "Backup: $BK"
echo "PRONTO: rascunho em espera não barra mais a versão de outro site."
exit 0
