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
php -r 'require "$argv[1]/doodle.php"; foreach (json_decode(file_get_contents("$argv[1]/datas.json"), true) as $i) { $h = radar_doodle_html(radar_doodle_data($i["de"], 2027), $argv[1]); if (substr_count($h, "<svg") !== 2) exit(1); echo "Arte conferida: $i[nome]\n"; }' "$T/p" || parar "uma das datas não gerou a arte."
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
echo "PRONTO: doodles instalados; hoje $([ "$quer" = 1 ] && echo há um no ar || echo o banner é o normal)."
exit 0
