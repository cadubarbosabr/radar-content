<?php
// Grava no site uma revisão já aprovada pelo validador. Uso: php aplicar.php PASTA_POSTS REVISAO.json PASTA_BACKUP
// Só mexe em título, resumo, fato e "Na prática". Campo vazio na revisão = não mexer.
[$_, $pasta, $lista, $bk] = $argv;
$rev = json_decode((string)file_get_contents($lista), true);
if (!is_array($rev)) { fwrite(STDERR, "Revisão inválida\n"); exit(2); }
$rev = array_column($rev, null, 'id');
$n = 0;
$achadas = 0;
foreach (glob($pasta . '/20*.md') ?: [] as $f) {
    $r = $rev[substr(md5(basename($f)), 0, 8)] ?? null;
    if (!$r) continue;
    $achadas++;
    $s = $antes = (string)file_get_contents($f);
    $linha = static function (string $re, string $novo) use (&$s): int {
        $s = preg_replace_callback($re, static fn(array $m): string => $m[1] . $novo . ($m[2] ?? ''), $s, 1, $q) ?? $s;
        return (int)$q;
    };
    if ($r['titulo'] !== '') {
        $linha('/^(title: ").*("\s*)$/m', $r['titulo']);
        $linha('/^(### ).*$/m', $r['titulo']);
    }
    if ($r['fato'] !== '') {
        $linha('/^(excerpt: ").*("\s*)$/m', mb_strlen($r['fato'], 'UTF-8') > 200 ? rtrim(mb_substr($r['fato'], 0, 197, 'UTF-8')) . '…' : $r['fato']);
        $linha('/^(- \*\*O Fato:\*\* ).*$/m', $r['fato']);
        $s = preg_replace('/^- \*\*Contexto:\*\* .*\n/m', '', $s, 1) ?? $s; // o contexto antigo repetiria o fato novo
    }
    if ($r['pratica'] !== '' && $linha('/^(- \*\*(?:Insight|Na prática):\*\* ).*$/mu', $r['pratica']) === 0) {
        $s = preg_replace_callback('/^- \*\*Fonte Original/m', static fn(array $m): string => '- **Na prática:** ' . $r['pratica'] . "\n" . $m[0], $s, 1) ?? $s;
    }
    if ($s === $antes) continue;
    if (!copy($f, $bk . '/' . basename($f)) || file_put_contents($f, $s, LOCK_EX) !== strlen($s)) { fwrite(STDERR, "Falha em $f\n"); exit(1); }
    $n++;
}
if ($achadas !== count($rev)) { fwrite(STDERR, "Achei $achadas de " . count($rev) . " notícias\n"); exit(1); }
echo $n, "\n";
