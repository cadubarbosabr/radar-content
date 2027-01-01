#!/bin/bash
# Aposenta a aba Briefing: reclassifica os 10 posts existentes nas categorias corretas,
# troca o fallback "Briefing" para "Technology" em default.php e materia.php,
# reconstrói o índice e confere o portal no ar. Faz backup e desfaz tudo se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
SKIP_HTTP="${SKIP_HTTP:-0}"
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
[ -d "$SITE/posts" ] && [ -f "$SITE/default.php" ] || parar "não achei o Radar em $SITE."

cat > "$T/aposentar.php" <<'PHP'
<?php
// Uso: php aposentar.php SITE PASTA_BACKUP
[$_, $site, $bk] = $argv;
$postsDir = $site . '/posts';

$mapa = [
    '5e83c1d2491deef1689ce6bef780029d' => 'Technology', // Controles de exportação de chips dos EUA / China
    'dc7d161a323f7291edef87b586d434e9' => 'Technology', // Indústria de robôs humanoides da China
    '200d37993043e9784d82115bef0d2dfe' => 'Technology', // China ameaça contramedidas / projeto de chips
    'da140e70b3ebd9d302e1ee1a43bc2a84' => 'Business',   // SoftBank / SB Energy / data center de US$ 500 bi
    'fc644c71d3c83a9e4a508737d30e5c65' => 'Cyber',      // Estratégia cibernética do Pentágono
    'e670f1ef7592f1f7a3b0ac42e83bcb06' => 'AI',         // Meta revela Muse Glimmer 1.5
    'ecd3e206f9af479345dcf339aa9c5867' => 'IAM',        // Autenticação multifator / ITDR
    '03837a7fdfcb91504dbf1005cbd33466' => 'IAM',        // Infraestrutura de confiança / MFA / NHI
    '44af4032ce7dedc5f050aadb3ab012b5' => 'Business',   // O Expurgo de Volatilidade & A Soberania Energética
    '88c0fa22b8214c8f5cc8432e4aec4ed2' => 'Business',   // O Fim da Economia do Seat: A Era do Agente Chegou
];

$movidos = 0;
$desconhecidos = [];

foreach (glob($postsDir . '/*.md') ?: [] as $f) {
    $raw = (string)file_get_contents($f);
    if (!preg_match('/^(---\s*\r?\n)(.*?)(\r?\n---\s*\r?\n)(.*)$/s', $raw, $m)) {
        continue;
    }
    if (!preg_match('/^category:\s*["\']?Briefing["\']?\s*$/mi', $m[2])) {
        continue;
    }
    $id = md5(basename($f));
    if (!isset($mapa[$id])) {
        $desconhecidos[] = basename($f) . " ($id)";
        continue;
    }
    $novaCat = $mapa[$id];
    $novoMeta = preg_replace(
        '/^(category:\s*)["\']?Briefing["\']?(\r?)$/mi',
        '$1"' . $novaCat . '"$2',
        $m[2],
        1,
        $count
    );
    if (!is_string($novoMeta) || $count !== 1) {
        fwrite(STDERR, "Falha ao reclassificar frontmatter em " . basename($f) . "\n");
        exit(1);
    }
    $novo = $m[1] . $novoMeta . $m[3] . $m[4];
    if (!is_file("$bk/posts/" . basename($f)) && !copy($f, "$bk/posts/" . basename($f))) {
        fwrite(STDERR, "Falha no backup de " . basename($f) . "\n");
        exit(1);
    }
    if (file_put_contents($f, $novo, LOCK_EX) !== strlen($novo)) {
        fwrite(STDERR, "Falha ao gravar " . basename($f) . "\n");
        exit(1);
    }
    echo "RECLASSIFICADO: " . basename($f) . " -> {$novaCat}\n";
    $movidos++;
}

if ($desconhecidos !== []) {
    fwrite(STDERR, "Encontrados posts Briefing fora do mapa: " . implode(', ', $desconhecidos) . "\n");
    exit(2);
}

// Confirma que nenhum post em posts/ permanece com category Briefing
$restantes = 0;
foreach (glob($postsDir . '/*.md') ?: [] as $f) {
    $raw = (string)file_get_contents($f);
    if (preg_match('/^---\s*\r?\n(.*?)\r?\n---\s*\r?\n/s', $raw, $m)
        && preg_match('/^category:\s*["\']?Briefing["\']?\s*$/mi', $m[1])) {
        $restantes++;
    }
}
if ($restantes > 0) {
    fwrite(STDERR, "Ainda restam {$restantes} posts em Briefing.\n");
    exit(3);
}

// Troca fallback 'Briefing' -> 'Technology' em default.php e materia.php (se presente)
$fallbacks = 0;
foreach (['default.php', 'materia.php'] as $arq) {
    $path = $site . '/' . $arq;
    if (!is_file($path)) {
        continue;
    }
    $antes = (string)file_get_contents($path);
    $depois = str_replace("?? 'Briefing'", "?? 'Technology'", $antes, $c);
    if ($c === 0 || $depois === $antes) {
        continue;
    }
    $tmp = $bk . '/' . $arq . '.novo';
    if (file_put_contents($tmp, $depois) !== strlen($depois)) {
        fwrite(STDERR, "Falha ao preparar {$arq}\n");
        exit(1);
    }
    exec('php -l ' . escapeshellarg($tmp) . ' 2>&1', $lintOut, $lintCode);
    if ($lintCode !== 0) {
        fwrite(STDERR, "Erro de sintaxe em {$arq}: " . implode(' ', $lintOut) . "\n");
        exit(1);
    }
    if (!copy($path, "$bk/$arq")) {
        fwrite(STDERR, "Falha no backup de {$arq}\n");
        exit(1);
    }
    if (file_put_contents($path, $depois, LOCK_EX) !== strlen($depois)) {
        fwrite(STDERR, "Falha ao gravar {$arq}\n");
        exit(1);
    }
    unlink($tmp);
    echo "FALLBACK: {$arq} ({$c} substituição)\n";
    $fallbacks += $c;
}

echo "RESUMO: movidos={$movidos} fallbacks={$fallbacks}\n";
PHP

php -l "$T/aposentar.php" >/dev/null || parar "erro interno de sintaxe no script."

BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-briefing"
mkdir -p "$BK/posts" || parar "o backup falhou."

indice() {
  [ -f "$SITE/scripts/radar-index.php" ] || return 0
  php -r 'require $argv[1] . "/scripts/radar-index.php"; radar_build_posts_index($argv[1]);' "$SITE" >/dev/null 2>"$T/indice" && ! grep -qE 'Fatal|Parse' "$T/indice"
}

desfazer() {
  for f in "$BK"/posts/*.md; do [ -f "$f" ] && cp -p "$f" "$SITE/posts/"; done
  for a in default.php materia.php; do [ -f "$BK/$a" ] && cp -p "$BK/$a" "$SITE/$a"; done
  indice || true
  echo "PAROU: $1 O site voltou ao que era."
  exit 1
}

SAIDA="$(php "$T/aposentar.php" "$SITE" "$BK" 2>&1)" || { echo "$SAIDA"; desfazer "a reclassificação falhou."; }
echo "$SAIDA"

if echo "$SAIDA" | grep -q "RESUMO: movidos=0 fallbacks=0"; then
  rmdir "$BK/posts" "$BK" 2>/dev/null || true
  echo "PRONTO: a aba Briefing já estava aposentada."
  exit 0
fi

indice || desfazer "o índice de notícias não pôde ser refeito."
echo "Backup: $BK"

if [ "$SKIP_HTTP" != "1" ]; then
  sleep "${ESPERA:-2}"
  HOME_HTML="$T/home.html"
  c=$(curl -sL -m 25 -o "$HOME_HTML" -w '%{http_code}' "$URL/?r=$RANDOM")
  [ "$c" = 200 ] || desfazer "a página inicial respondeu $c."
  if grep -q 'data-filter="Briefing"' "$HOME_HTML"; then
    desfazer "o botão Briefing ainda aparece na página inicial."
  fi
  c2=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/noticia/x-e670f1ef?r=$RANDOM")
  [ "$c2" = 200 ] || desfazer "a matéria reclassificada de teste respondeu $c2."
fi

echo "PRONTO: aba Briefing aposentada com sucesso."
exit 0
