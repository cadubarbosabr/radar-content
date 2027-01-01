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
