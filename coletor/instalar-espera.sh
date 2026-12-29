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
#PACOTE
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
