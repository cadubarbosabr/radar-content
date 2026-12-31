#!/bin/bash
# Regra própria de GoodNews: 4 feeds RSS diretos (3 EN traduzidos para PT-BR + 1 PT-BR nativo),
# precedência própria, filtro contra notícias negativas/ruído e 1 vaga reservada por coleta.
# Faz backup, roda a prova do coletor, simula uma coleta e desfaz se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
CRON="$SITE/scripts/radar-cron.php"
NOVO="$SITE/scripts/radar-cron-novo-$$.php"
AQUI="$(cd "$(dirname "$0")" && pwd)"
T="$(mktemp -d)"
trap 'rm -rf "$T" "$NOVO"' EXIT

parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
[ -f "$CRON" ] && [ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
grep -q 'function radar_is_goodnews' "$CRON" && { echo "PRONTO: a regra própria de GoodNews já estava instalada."; exit 0; }
grep -q 'function radar_is_brazil' "$CRON" || parar "falta a base de fontes brasileiras neste coletor."
[ -f "$AQUI/corrigir-goodnews.php" ] || parar "não achei corrigir-goodnews.php ao lado do instalador."

php "$AQUI/corrigir-goodnews.php" "$CRON" "$NOVO" || parar "a correção não se aplica a este coletor."
php -l "$NOVO" >/dev/null || parar "erro de sintaxe PHP na versão nova."

if [ -f "$AQUI/../harness/prova/rodar.php" ] && [ -f "$AQUI/../harness/prova/casos.json" ]; then
  php "$AQUI/../harness/prova/rodar.php" "$NOVO" "$AQUI/../harness/prova/casos.json" || parar "a versão nova não passou na prova."
fi

timeout 115 php "$NOVO" --dry-run --max=10 > "$T/saida" 2>&1 || { tail -5 "$T/saida"; parar "a simulação falhou."; }
grep -E 'PHP (Fatal|Parse|Warning)|Fatal error|Warning:' "$T/saida" && parar "a simulação mostrou erro."
grep -q 'Coleta paralela finalizada: [5-9][0-9] fontes OK' "$T/saida" || parar "poucas fontes responderam na simulação."

BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-goodnews"
mkdir -p "$BK" && cp -p "$CRON" "$BK/" || parar "o backup falhou."
chmod --reference="$CRON" "$NOVO" 2>/dev/null || chmod 644 "$NOVO"
mv -f "$NOVO" "$CRON" || parar "não consegui trocar o coletor."

c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM")
[ "$c" = 200 ] || { cp -p "$BK/radar-cron.php" "$CRON"; echo "PAROU: a página inicial respondeu $c. O coletor voltou ao que era."; exit 1; }

echo "Backup: $BK"
echo "PRONTO: regra própria de GoodNews instalada (4 feeds diretos, saída em PT-BR e 1 vaga reservada por coleta)."
exit 0
