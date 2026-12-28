#!/bin/bash
# Troca um arquivo de dados do Radar (catálogo ou edições). Faz backup, confere a página e desfaz se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"; URL="${URL:-https://radar.cadubarbosa.com.br}"
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
parar() { echo "PAROU: $1"; exit 1; }
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null || parar "o arquivo chegou incompleto. Nada foi alterado."
. "$T/config"; ALVO="$SITE/$AREA/$ARQ"
[ -f "$ALVO" ] || parar "não achei $AREA/$ARQ. Nada foi alterado."
[ "$(sha256sum "$T/$ARQ" | cut -c1-64)" = "$DEPOIS" ] || parar "o arquivo chegou diferente. Nada foi alterado."
[ "$(sha256sum "$ALVO" | cut -c1-64)" = "$ANTES" ] || parar "o arquivo do site mudou desde a leitura. Nada foi alterado."
php -r 'exit(is_array(json_decode(file_get_contents($argv[1]), true)) ? 0 : 1);' "$T/$ARQ" || parar "JSON inválido. Nada foi alterado."
[ -z "${SIMULAR:-}" ] || { echo "PRONTO: simulação, nada foi alterado."; exit 0; }
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-$AREA"
mkdir -p "$BK" && cp -p "$ALVO" "$BK/" || parar "o backup falhou. Nada foi alterado."
echo "Backup: $(basename "$BK")"
troca() { cp "$1" "$ALVO.novo" && chmod 644 "$ALVO.novo" && mv "$ALVO.novo" "$ALVO"; }
desfazer() { troca "$BK/$ARQ" || parar "$1. ATENÇÃO: não consegui voltar o arquivo; o original está em $BK."; parar "$1. O site voltou ao que era."; }
troca "$T/$ARQ" || desfazer "não consegui copiar o arquivo"
sleep "${ESPERA:-3}"
C=$(curl -sL -m 30 -o "$T/p.html" -w '%{http_code}' "$URL/$PAGINA?r=$RANDOM$RANDOM")
[ "$C" = 200 ] || desfazer "a página respondeu $C"
while IFS= read -r l; do [ -z "$l" ] || grep -qF -- "$l" "$T/p.html" || desfazer "a página abriu sem o texto novo"; done < "$T/prova.txt"
echo "PRONTO: $URL/$PAGINA"
exit 0
