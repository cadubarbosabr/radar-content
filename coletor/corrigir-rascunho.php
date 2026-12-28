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
