#!/bin/bash
# Só leitura. AREA=produtos-ia devolve o catálogo do servidor; AREA=resumo devolve as edições e as notícias dos últimos 35 dias.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
case "${AREA:-}" in produtos-ia) A=catalogo.json;; resumo) A=edicoes.json;; *) echo "PAROU: área desconhecida."; exit 1;; esac
[ -s "$SITE/$AREA/$A" ] || { echo "PAROU: não achei $AREA/$A."; exit 1; }
base64 -w 0 "$SITE/$AREA/$A" | sed 's/^/DADOS:/'; echo
if [ "$AREA" = resumo ]; then
SITE="$SITE" php -r '
  $s = file_get_contents(getenv("SITE") . "/materia.php");
  $i = strpos($s, "/* ---------- Sitemap do mês"); if (!$i) exit(1);
  // Usa as mesmas funções da página, para título, fonte e endereço saírem iguais
  eval(str_replace("__DIR__", var_export(getenv("SITE"), true), substr($s, 5, $i - 5)));
  $o = [];
  foreach (arquivos() as $f) { $p = ler($f); if (!$p || !$p["nova"] || $p["ts"] < time() - 35 * 86400) continue;
    $o[] = ["id" => substr($p["id"], 0, 8), "data" => date("Y-m-d", $p["ts"])] + array_intersect_key($p, array_flip(["titulo", "fato", "pratica", "categoria", "fonte", "link", "url"])); }
  echo "NOTICIAS:", base64_encode(gzencode(json_encode($o, JSON_UNESCAPED_UNICODE | JSON_INVALID_UTF8_SUBSTITUTE))), "\n";
' || { echo "PAROU: não consegui ler as notícias."; exit 1; }
fi
echo "PRONTO: leitura de $AREA."
