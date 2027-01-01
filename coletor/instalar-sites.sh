#!/bin/bash
# Site que recusa a leitura da matéria deixa de gerar rascunho, mas continua contando na importância do assunto.
# Confere a versão do coletor, roda a prova, simula uma coleta, faz backup e só então troca o arquivo.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
CRON="$SITE/scripts/radar-cron.php"; NOVO="$SITE/scripts/radar-cron-novo-$$.php"
ANTES=003a2e37e4ff4aa43d01b01dc59082594ff205562133b6615b97cc0d79e9a032
DEPOIS=b10045357e981a7424dbadd140a3a9e55941b8471b560423b3da8d597ff43435
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
T="$(mktemp -d)"; trap 'rm -rf "$T" "$NOVO"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
soma() { sha256sum "$1" | cut -d' ' -f1; }
[ -f "$CRON" ] && [ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
[ "$(soma "$CRON")" = "$DEPOIS" ] && { echo "PRONTO: a correção já estava instalada."; exit 0; }
[ "$(soma "$CRON")" = "$ANTES" ] || parar "o coletor no servidor não é a versão esperada."
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/casos.json" ] || parar "o arquivo chegou incompleto."
php "$T/corrigir-sites.php" "$CRON" "$NOVO" || parar "a correção não se aplica a este coletor."
[ "$(soma "$NOVO")" = "$DEPOIS" ] && php -l "$NOVO" >/dev/null || parar "a versão corrigida não é a que foi testada."
php "$T/rodar.php" "$NOVO" "$T/casos.json" || parar "a versão nova não passou na prova."
timeout 115 php "$NOVO" --dry-run --max=10 > "$T/saida" 2>&1 || { tail -5 "$T/saida"; parar "a simulação falhou."; }
grep -E 'PHP (Fatal|Parse|Warning)|Fatal error|Warning:' "$T/saida" && parar "a simulação mostrou erro."
grep -q 'Coleta paralela finalizada: [5-9][0-9] fontes OK' "$T/saida" || parar "poucas fontes responderam na simulação."
grep -q "Fora das vagas" "$T/saida" && grep -c "Publicaria" "$T/saida" | grep -qv "^0$" || parar "a simulação não trouxe notícia."
grep -E "Coleta paralela|Fora das vagas|Publicaria" "$T/saida" | sed -E "s/ \| thumb=.*//"
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-sites"
mkdir -p "$BK" && cp -p "$CRON" "$BK/" || parar "o backup falhou."
chmod --reference="$CRON" "$NOVO" 2>/dev/null || chmod 644 "$NOVO"
mv -f "$NOVO" "$CRON" || parar "não consegui trocar o coletor."
c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM")
[ "$c" = 200 ] || { cp -p "$BK/radar-cron.php" "$CRON"; echo "PAROU: a página inicial respondeu $c. O coletor voltou ao que era."; exit 1; }
echo "Backup: $BK"
echo "PRONTO: os sites que recusam a leitura não geram mais rascunho."
exit 0
#PACOTE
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
lm3Zlm3Zlm3Zlm3Zlu0jtP8GQVdu2wBQAAA=
