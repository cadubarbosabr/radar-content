<?php
// Passa para o português do Brasil o título e o texto dos posts publicados nos últimos 40 dias.
// Uso: php corrigir-posts-ptbr.php PASTA_POSTS PASTA_BACKUP
require __DIR__ . '/pt-br.inc.php';
[$_, $pasta, $bk] = $argv;
$n = 0;
$desde = date('Y-m-d', time() - 40 * 86400);
foreach (glob($pasta . '/20*.md') ?: [] as $f) {
    if (substr(basename($f), 0, 10) < $desde) continue;
    $antes = (string)file_get_contents($f);
    $s = preg_replace_callback('/^(title: |excerpt: |### |- \*\*O Fato:\*\* |- \*\*Contexto:\*\* )(.*)$/m', static fn(array $m): string => $m[1] . radar_pt_br(preg_replace('/[\x{200B}\x{FEFF}]/u', '', $m[2]) ?? $m[2]), $antes);
    if (!is_string($s) || $s === $antes) continue;
    // O backup guarda a versão original, mesmo se outro conserto já tiver mexido no arquivo
    if (!is_file("$bk/" . basename($f)) && !copy($f, "$bk/" . basename($f))) { fwrite(STDERR, "Falha no backup de $f\n"); exit(1); }
    if (file_put_contents($f, $s, LOCK_EX) !== strlen($s)) { fwrite(STDERR, "Falha em $f\n"); exit(1); }
    $n++;
}
echo $n, "\n";
