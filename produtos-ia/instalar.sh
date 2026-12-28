#!/bin/bash
# Instala a área Produtos de IA no Radar e o link no menu. Faz backup, testa e desfaz se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
ZIP="$(cd "$(dirname "$0")" && pwd)/radar-produtos-ia-v2.zip"
parar() { echo "PAROU: $1"; exit 1; }
cd "$SITE" 2>/dev/null && [ -f default.php ] || parar "não achei o site em $SITE. Nada foi alterado."
[ -f "$ZIP" ] || parar "não achei $ZIP. Nada foi alterado."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK" && cp -p default.php "$BK/" || parar "o backup falhou. Nada foi alterado."
[ ! -d produtos-ia ] || cp -rp produtos-ia "$BK/" || parar "o backup falhou. Nada foi alterado."
echo "Backup: $BK"
desfazer() {
  cp -p "$BK/default.php" default.php
  [ ! -d produtos-ia ] || mv produtos-ia "$BK/produtos-ia-com-falha"
  [ ! -d "$BK/produtos-ia" ] || cp -rp "$BK/produtos-ia" .
  parar "$1. O site voltou ao que era."
}
unzip -oq "$ZIP" || desfazer "o pacote não abriu"
chmod 755 produtos-ia; chmod 644 produtos-ia/.htaccess produtos-ia/*
if ! grep -q 'href="/produtos-ia/"' default.php; then
  php -r '
    $s = file_get_contents("default.php");
    $link = "\n                <a href=\"/produtos-ia/\" class=\"filter-btn shrink-0 px-5 py-2 text-xs font-bold uppercase tracking-wider transition-all border border-white/10\" style=\"color:#d3a656\">Produtos de IA</a>";
    $n = 0;
    $s = preg_replace_callback("~aria-label=\"Categorias do Radar\">.*?data-filter=\"all\">Todos</a>~s", function ($m) use ($link) { return $m[0] . $link; }, $s, 1, $n);
    if ($n !== 1 || !is_string($s)) exit(1);
    exit(file_put_contents("default.php", $s) === strlen($s) ? 0 : 1);
  ' || desfazer "não achei o menu no default.php"
  php -l default.php >/dev/null 2>&1 || desfazer "o default.php ficou inválido"
fi
sleep 3
testa() {
  t=$(curl -sL -m 25 -w '\n%{http_code}' "$URL/$1"); c=${t##*$'\n'}
  [ "$c" = 200 ] || desfazer "$3 respondeu $c"
  case "$t" in *"$2"*) ;; *) desfazer "$3 abriu sem o conteúdo esperado";; esac
}
testa "?v=$RANDOM" 'href="/produtos-ia/"' "a página inicial"
testa "produtos-ia/?v2=$RANDOM" 'Prazos que' "a área nova"
testa "produtos-ia/openai?v2=$RANDOM" 'OpenAI: o que mudou' "a página da OpenAI"
testa "produtos-ia/google?v3=$RANDOM" 'data-post="' "a parte dos posts do X"
testa "produtos-ia/x.js?v=1" 'platform.twitter.com' "o script dos posts"
testa "produtos-ia/sitemap.xml" '<urlset' "o sitemap da área"
echo "PRONTO: $URL/produtos-ia/"
