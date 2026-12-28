#!/bin/bash
# Monta a página de uma edição em um único HTML, para o dono ler antes de publicar.
# Uso: previa.sh EDICOES.json SAIDA.html [AAAA-MM-DD]
set -eu
AQUI="$(cd "$(dirname "$0")" && pwd)"; T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
cp "$AQUI/index.php" "$AQUI/estilo.css" "$T/"; cp "$1" "$T/edicoes.json"; touch "$T/edicoes-remoto.json"
V="${3:-}" php -r 'chdir($argv[1]); $_GET["v"] = getenv("V"); include "index.php";' "$T" > "$T/p.html"
python3 -I - "$T" "$2" <<'P'
import sys
t, saida = sys.argv[1:]
s, css = open(t + '/p.html').read(), open(t + '/estilo.css').read()
link = '<link rel="stylesheet" href="/resumo/estilo.css?v=1">'
assert s.count(link) == 1 and '<h1>' in s
s = s.replace(link, '<style>' + css + '</style>').replace('href="/', 'href="https://radar.cadubarbosa.com.br/')
open(saida, 'w').write(s)
P
echo "Prévia: $2"
