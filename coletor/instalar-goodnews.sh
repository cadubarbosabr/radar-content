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
8FIwqR199JX1fvSjH/3oR+fjG5+aoI4AUAAA
