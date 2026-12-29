#!/bin/bash
# Põe o doodle do topo no site: pasta doodle/ e uma linha no default.php.
# Testa uma cópia da página no servidor, faz backup, troca, confere no ar e desfaz se falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
PAG="$SITE/default.php"; EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
T="$(mktemp -d)"; PRE="$SITE/default-doodle-$$"; NOVA="$SITE/doodle-nova-$$"
trap 'rm -rf "$T" "$PRE"-*.php "$NOVA"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
[ -f "$PAG" ] && [ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
mkdir "$T/p" && sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T/p" 2>/dev/null && [ -s "$T/p/doodle.php" ] && [ -s "$T/p/arte/ano-novo-celular.svg" ] || parar "o arquivo chegou incompleto."
php -l "$T/p/doodle.php" >/dev/null || parar "o código do doodle tem erro."
cp -r "$T/p" "$NOVA" && chmod 755 "$NOVA" "$NOVA/arte" && chmod 644 "$NOVA"/*.* "$NOVA"/arte/* || parar "não consegui copiar a arte."
# Cópias da página: a definitiva e duas de teste, com a data fixa dentro e fora do período
cat > "$T/monta.php" <<'P'
<?php
[, $pag, $pre, $pasta] = $argv;
$s = (string)file_get_contents($pag);
if (strpos($s, 'radar_doodle_html') !== false) { copy($pag, "$pre-fim.php"); echo "A linha já estava no default.php.\n"; }
else {
    if (preg_match_all('/<header class="fixed top-0[^>]*>\s*(?=<div)/', $s, $m) !== 1) { echo "Não achei o topo da página como esperado.\n"; exit(2); }
    $linha = "<?php try { if (is_file(__DIR__ . '/doodle/doodle.php')) { require_once __DIR__ . '/doodle/doodle.php'; echo radar_doodle_html(radar_doodle_hoje(time())); } } catch (Throwable \$e) {} ?>";
    file_put_contents("$pre-fim.php", str_replace($m[0][0], $m[0][0] . $linha, $s));
}
$f = (string)file_get_contents("$pre-fim.php");
foreach (['dentro' => '2026-12-31', 'fora' => '2026-12-28'] as $n => $dia) {
    file_put_contents("$pre-$n.php", str_replace(['/doodle/doodle.php', 'radar_doodle_hoje(time())'], ["/$pasta/doodle.php", "'$dia'"], $f));
}
file_put_contents("$pre-antes.php", preg_replace('/<\?php try \{ if \(is_file\(__DIR__ \. \'\/doodle\/doodle\.php.*?\?>/', '', $f));
P
php "$T/monta.php" "$PAG" "$PRE" "$(basename "$NOVA")" || parar "a linha não entrou no default.php."
php -l "$PRE-fim.php" >/dev/null || parar "o default.php novo tem erro."
gera() { (cd "$SITE" && php "$PRE-$1.php") > "$T/$1.html" 2>"$T/$1.err"; }
# "há 5 min" pode virar entre uma cópia e outra: tenta até três vezes
for i in 1 2 3; do gera antes; gera fora; gera dentro; cmp -s "$T/antes.html" "$T/fora.html" && break; done
grep -q '</html>' "$T/antes.html" || parar "a página de teste não saiu inteira."
cmp -s "$T/antes.html" "$T/fora.html" || parar "fora da data, a página saiu diferente da atual."
grep -q 'id="doodle"' "$T/dentro.html" && grep -q 'Feliz 2027' "$T/dentro.html" && grep -q '</html>' "$T/dentro.html" || parar "o doodle não apareceu na página de teste."
php -r '[$a,$b]=[file_get_contents($argv[1]),file_get_contents($argv[2])]; exit(preg_replace("/<div id=\"doodle\".*?<!--\/doodle-->/s","",$b)===$a?0:1);' "$T/antes.html" "$T/dentro.html" || parar "o doodle mudou outra parte da página."
echo "Testes no servidor: fora da data, página idêntica; na data, só o doodle entra."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-doodle"
mkdir -p "$BK" && cp -p "$PAG" "$BK/" && { [ ! -d "$SITE/doodle" ] || cp -rp "$SITE/doodle" "$BK/"; } || parar "o backup falhou."
volta() { cp -p "$BK/default.php" "$PRE-volta.php" && mv -f "$PRE-volta.php" "$PAG"; rm -rf "$SITE/doodle"; [ ! -d "$BK/doodle" ] || cp -rp "$BK/doodle" "$SITE/doodle"; echo "PAROU: $1 O site voltou ao que era."; exit 1; }
chmod --reference="$PAG" "$PRE-fim.php" 2>/dev/null || chmod 644 "$PRE-fim.php"
rm -rf "$SITE/doodle"; mv "$NOVA" "$SITE/doodle" && mv -f "$PRE-fim.php" "$PAG" || volta "não consegui trocar os arquivos."
quer=$(php -r 'require $argv[1]; echo radar_doodle_html(radar_doodle_hoje(time())) === "" ? 0 : 1;' "$SITE/doodle/doodle.php")
for i in 1 2 3; do
  c=$(curl -sL -m 25 -o "$T/ar.html" -w '%{http_code}' "$URL/?r=$RANDOM$i"); tem=$(grep -c 'id="doodle"' "$T/ar.html")
  [ "$c" = 200 ] && [ "$tem" = "$quer" ] && grep -q '</html>' "$T/ar.html" && break
  [ "$i" = 3 ] && volta "a página no ar respondeu $c, com doodle=$tem e o esperado era $quer."
  sleep 5
done
echo "Backup: $BK"
echo "PRONTO: doodle instalado; hoje ele $([ "$quer" = 1 ] && echo aparece || echo não aparece)."
exit 0
#PACOTE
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
