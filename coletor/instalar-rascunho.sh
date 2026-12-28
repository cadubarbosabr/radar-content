#!/bin/bash
# Liga o modo rascunho do coletor: a coleta deixa de publicar sozinha.
# Confere se o coletor é o esperado, simula sem publicar, faz backup e só então troca o arquivo.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
CRON="$SITE/scripts/radar-cron.php"
NOVO="$SITE/scripts/radar-cron-novo-$$.php"
ANTES=73545789d00d23aca621593476131487b303ef42d0eadc9697d4ea3812f84353
DEPOIS=835b6de60dad28165077f43c1e416f5c3dcccacb61411f9f538eb361bbe4ac21
T="$(mktemp -d)"; SAIDA="$T/saida"
trap 'rm -rf "$T" "$NOVO"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
soma() { sha256sum "$1" | cut -d' ' -f1; }
[ -f "$CRON" ] && [ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
[ "$(soma "$CRON")" = "$DEPOIS" ] && { echo "PRONTO: o modo rascunho já estava ligado."; exit 0; }
[ "$(soma "$CRON")" = "$ANTES" ] || parar "o coletor no servidor não é a versão esperada."
cat > "$T/corrigir.php" <<'FIM_DA_CORRECAO'
<?php
// Quinta correção do coletor: a coleta vira rascunho, fora da área pública. Só harness/rascunho/publicar.php põe no ar.
// Uso: php corrigir-rascunho.php ENTRADA SAIDA   (a ENTRADA já precisa ter a correção do português)
$s = (string)file_get_contents($argv[1]);
if (strpos($s, 'function radar_known_posts') !== false) { echo "O coletor já tem a correção.\n"; exit(3); }
$troca = function (string $de, string $para, int $vezes = 1) use (&$s): void {
    $n = substr_count($s, $de);
    if ($n !== $vezes) { fwrite(STDERR, "Trecho encontrado {$n} vezes: " . substr($de, 0, 90) . "\n"); exit(2); }
    $s = str_replace($de, $para, $s);
};
$troca("\$HISTORY_DIR = \$ROOT_DIR . '/history';\n", <<<'N'
$HISTORY_DIR = $ROOT_DIR . '/history';
$DRAFTS_DIR = dirname($ROOT_DIR) . '/rascunhos'; // fora da área pública

/**
 * Notícias no ar e rascunhos à espera de tratamento: as duas contam como já publicadas na hora de barrar repetição.
 *
 * @return list<string>
 */
function radar_known_posts(string $postsDir): array
{
    return array_merge(glob($postsDir . '/20*.md') ?: [], glob(dirname($postsDir, 2) . '/rascunhos/20*.md') ?: []);
}

N);
$troca("foreach (glob(\$postsDir . '/20*.md') ?: [] as \$file) {", 'foreach (radar_known_posts($postsDir) as $file) {', 2);
$troca("radar_ensure_dirs(\$POSTS_DIR, \$IMAGES_DIR, \$HISTORY_DIR);\n", <<<'N'
radar_ensure_dirs($POSTS_DIR, $IMAGES_DIR, $HISTORY_DIR);
if (!$dryRun && !is_dir($DRAFTS_DIR) && !@mkdir($DRAFTS_DIR, 0700, true)) {
    radar_log($HISTORY_DIR, 'ERRO: não consegui criar a pasta de rascunhos. Nada foi coletado.');
    exit(1);
}

N);
$troca("    \$targetPath = \$POSTS_DIR . '/' . \$built['filename'];\n", "    \$targetPath = \$DRAFTS_DIR . '/' . \$built['filename'];\n");
$troca('"PUBLICADO [{$built[\'category\']}] ({$built[\'engine\']}, score={$cand[\'score\']}): {$built[\'title\']} | thumb={$built[\'image\']} -> https://radar.cadubarbosa.com.br/?id={$built[\'id\']}"', '"RASCUNHO [{$built[\'category\']}] ({$built[\'engine\']}, score={$cand[\'score\']}): {$built[\'title\']} | thumb={$built[\'image\']}"');
$troca('Total publicado nesta execução', 'Total de rascunhos nesta execução');
file_put_contents($argv[2], $s);
echo "Correção aplicada.\n";
FIM_DA_CORRECAO
php "$T/corrigir.php" "$CRON" "$NOVO" || parar "a correção não se aplica a este coletor."
[ "$(soma "$NOVO")" = "$DEPOIS" ] && php -l "$NOVO" >/dev/null || parar "a versão corrigida não é a que foi testada."
RAS="$(dirname "$SITE")/rascunhos"
mkdir -p -m 700 "$RAS" && touch "$RAS/.teste" && rm -f "$RAS/.teste" || parar "não consegui criar a pasta de rascunhos."
echo "Simulando uma coleta, sem publicar (até 2 minutos)..."
timeout 115 php "$NOVO" --dry-run --max=10 > "$SAIDA" 2>&1 || { tail -5 "$SAIDA"; parar "a simulação falhou."; }
grep -qE 'PHP (Fatal|Parse|Warning)|Fatal error|Warning:' "$SAIDA" && { grep -E 'Fatal|Parse|Warning' "$SAIDA" | head -3; parar "a simulação mostrou erro."; }
grep -q 'Coleta paralela finalizada: [5-9][0-9] fontes OK' "$SAIDA" || parar "poucas fontes responderam na simulação."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-rascunho"
mkdir -p "$BK/scripts" && cp -p "$CRON" "$BK/scripts/" || parar "o backup falhou."
chmod --reference="$CRON" "$NOVO" 2>/dev/null || chmod 644 "$NOVO"
mv -f "$NOVO" "$CRON" || parar "não consegui trocar o coletor."
echo "Backup: $BK"
c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM")
[ "$c" = 200 ] || { cp -p "$BK/scripts/radar-cron.php" "$CRON"; echo "PAROU: a página inicial respondeu $c. O coletor voltou ao que era."; exit 1; }
echo "PRONTO: a coleta agora só cria rascunhos."
exit 0
