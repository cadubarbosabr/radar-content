#!/bin/bash
# Instala o Resumo da Semana no Radar e o link no menu. Faz backup, testa e desfaz se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
parar() { echo "PAROU: $1"; exit 1; }
cd "$SITE" 2>/dev/null && [ -f default.php ] || parar "não achei o site em $SITE. Nada foi alterado."
NOVA="$(mktemp -d)"; trap 'rm -rf "$NOVA"' EXIT
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$NOVA" 2>/dev/null && [ -s "$NOVA/edicoes.json" ] || parar "o arquivo chegou incompleto. Nada foi alterado."
php -l "$NOVA/index.php" >/dev/null 2>&1 || parar "o PHP deste servidor não aceitou a página. Nada foi alterado."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK" && cp -p default.php "$BK/" || parar "o backup falhou. Nada foi alterado."
[ ! -e resumo ] || cp -rp resumo "$BK/" || parar "o backup falhou. Nada foi alterado."
echo "Backup: $BK"
desfazer() {
  cp -p "$BK/default.php" default.php
  [ ! -e resumo ] || mv resumo "$BK/resumo-com-falha"
  [ ! -e "$BK/resumo" ] || cp -rp "$BK/resumo" .
  parar "$1. O site voltou ao que era."
}
mkdir -p resumo && cp "$NOVA/.htaccess" "$NOVA"/* resumo/ || desfazer "não consegui copiar os arquivos"
chmod 755 resumo; chmod 644 resumo/.htaccess resumo/*
if ! grep -q 'href="/resumo/"' default.php; then
  php -r '
    $s = file_get_contents("default.php");
    $link = "\n                <a href=\"/resumo/\" class=\"filter-btn shrink-0 px-5 py-2 text-xs font-bold uppercase tracking-wider transition-all border border-white/10\" style=\"color:#d3a656\">Resumo da Semana</a>";
    $n = 0;
    $s = preg_replace_callback("~aria-label=\"Categorias do Radar\">.*?data-filter=\"all\">Todos</a>~s", function ($m) use ($link) { return $m[0] . $link; }, $s, 1, $n);
    if ($n !== 1 || !is_string($s)) exit(1);
    exit(file_put_contents("default.php", $s) === strlen($s) ? 0 : 1);
  ' || desfazer "não achei o menu no default.php"
  php -l default.php >/dev/null 2>&1 || desfazer "o default.php ficou inválido"
fi
sleep "${ESPERA:-3}"
testa() {
  t=$(curl -sL -m 25 -w '\n%{http_code}' "$URL/$1"); c=${t##*$'\n'}
  [ "$c" = 200 ] || desfazer "$3 respondeu $c"
  case "$t" in *"$2"*) ;; *) desfazer "$3 abriu sem o conteúdo esperado";; esac
}
testa "?v=$RANDOM" 'href="/resumo/"' "a página inicial"
testa "resumo/?r=$RANDOM" 'O que muda na prática' "o Resumo da Semana"
testa "resumo/2026-12-26?r=$RANDOM" 'A credencial guardada' "a edição de 26 de dezembro"
testa "resumo/estilo.css?v=1" '.faixa' "o estilo da página"
testa "resumo/sitemap.xml" '<urlset' "o sitemap da área"
echo "PRONTO: $URL/resumo/"
exit 0
#PACOTE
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
