<?php
// Conserta títulos e textos já publicados. Uso: php corrigir-textos.php PASTA_POSTS TEXTOS.json [PASTA_BACKUP]
// Sem PASTA_BACKUP só mostra o que mudaria.
[$_, $pasta, $lista] = $argv; $bk = $argv[3] ?? '';
$fix = json_decode((string)file_get_contents($lista), true);
if (!is_array($fix)) { fwrite(STDERR, "Lista inválida\n"); exit(2); }
$n = 0;
foreach (glob($pasta . '/*.md') ?: [] as $f) {
    $x = $fix[substr(md5(basename($f)), 0, 8)] ?? null;
    if (!$x) continue;
    $s = $antes = (string)file_get_contents($f);
    $linha = static function (string $re, string $novo) use (&$s): void { $s = preg_replace_callback($re, static fn(array $m): string => $m[1] . $novo . ($m[2] ?? ''), $s, 1) ?? $s; };
    foreach ($x['trocas'] ?? [] as [$a, $b]) $s = str_replace($a, $b, $s);
    if (isset($x['titulo'])) {
        $linha('/^(title: ").*("\s*)$/m', $x['titulo']);
        $linha('/^(### ).*$/m', $x['titulo']);
    }
    if (isset($x['fato'])) {
        $r = mb_strlen($x['fato'], 'UTF-8') > 200 ? rtrim(mb_substr($x['fato'], 0, 197, 'UTF-8')) . '…' : $x['fato'];
        $linha('/^(excerpt: ").*("\s*)$/m', str_replace('"', "'", $r));
        $linha('/^(- \*\*O Fato:\*\* ).*$/m', $x['fato']);
    }
    if (isset($x['contexto'])) {
        if ($x['contexto'] === '') $s = preg_replace('/^- \*\*Contexto:\*\* .*\n/m', '', $s, 1) ?? $s;
        else $linha('/^(- \*\*Contexto:\*\* ).*$/m', $x['contexto']);
    }
    if ($s === $antes) continue;
    if ($bk !== '') {
        if (!copy($f, $bk . '/' . basename($f)) || file_put_contents($f, $s, LOCK_EX) !== strlen($s)) { fwrite(STDERR, "Falha em $f\n"); exit(1); }
    }
    $n++;
}
echo $n, "\n";
