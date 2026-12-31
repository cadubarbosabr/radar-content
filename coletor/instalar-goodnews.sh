#!/bin/bash
# Regra própria de GoodNews: 4 feeds RSS diretos (3 EN traduzidos para PT-BR + 1 PT-BR nativo),
# precedência própria, filtro contra notícias negativas/ruído e 1 vaga reservada por coleta.
# Autocontido para o entregar.yml: faz backup, roda a prova do coletor, simula uma coleta e desfaz se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
CRON="$SITE/scripts/radar-cron.php"
NOVO="$SITE/scripts/radar-cron-novo-$$.php"
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
T="$(mktemp -d)"
trap 'rm -rf "$T" "$NOVO"' EXIT

parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
[ -f "$CRON" ] && [ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
grep -q 'function radar_is_goodnews' "$CRON" && { echo "PRONTO: a regra própria de GoodNews já estava instalada."; exit 0; }
grep -q 'function radar_is_brazil' "$CRON" || parar "falta a base de fontes brasileiras neste coletor."
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/corrigir-goodnews.php" ] && [ -s "$T/casos.json" ] || parar "o pacote interno chegou incompleto."

php "$T/corrigir-goodnews.php" "$CRON" "$NOVO" || parar "a correção não se aplica a este coletor."
php -l "$NOVO" >/dev/null || parar "erro de sintaxe PHP na versão nova."
php "$T/rodar.php" "$NOVO" "$T/casos.json" || parar "a versão nova não passou na prova."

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
#PACOTE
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
