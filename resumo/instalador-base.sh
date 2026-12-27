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
