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
#PACOTE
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
V/b5/wSIc2kA+AIA
