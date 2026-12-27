<?php
// Põe no ar os rascunhos aprovados e separa os descartados. Uso: php publicar.php SITE TRATAMENTO.json PASTA_BACKUP
// Rascunho que não está na lista continua esperando. Descartado vai para rascunhos/descartados, nunca é apagado.
[$_, $site, $lista, $bk] = $argv;
$ras = dirname($site) . '/rascunhos';
$falha = static function (string $m): never { fwrite(STDERR, $m . "\n"); exit(1); };
$itens = json_decode((string)file_get_contents($lista), true);
if (!is_array($itens) || $itens === []) $falha('Lista inválida');
$arq = [];
foreach (glob($ras . '/20*.md') ?: [] as $f) $arq[substr(md5(basename($f)), 0, 8)] = $f;

// 1. Prepara tudo na memória: se um item falhar, nada é gravado
$novos = $fora = [];
foreach ($itens as $r) {
    $f = $arq[$r['id']] ?? null;
    if ($f === null) $falha("Rascunho {$r['id']} não encontrado");
    if ($r['acao'] === 'descartar') { $fora[] = $f; continue; }
    if ($r['acao'] !== 'publicar' || $r['titulo'] === '' || $r['fato'] === '') $falha("Rascunho {$r['id']} sem tratamento");
    if (is_file($site . '/posts/' . basename($f))) $falha("A notícia {$r['id']} já está no ar");
    $s = (string)file_get_contents($f);
    $linha = static function (string $re, string $novo) use (&$s, $r, $falha): void {
        $s = preg_replace_callback($re, static fn(array $m): string => $m[1] . $novo . ($m[2] ?? ''), $s, 1, $q) ?? $s;
        if ($q !== 1) $falha("Rascunho {$r['id']} fora do formato");
    };
    $linha('/^(title: ").*("\s*)$/m', $r['titulo']);
    $linha('/^(### ).*$/m', $r['titulo']);
    $linha('/^(excerpt: ").*("\s*)$/m', mb_strlen($r['fato'], 'UTF-8') > 200 ? rtrim(mb_substr($r['fato'], 0, 197, 'UTF-8')) . '…' : $r['fato']);
    $linha('/^(- \*\*O Fato:\*\* ).*$/m', $r['fato']);
    $s = preg_replace('/^- \*\*(?:Contexto|Insight|Na prática):\*\* .*\n/mu', '', $s) ?? $s;
    if ($r['pratica'] !== '') $linha('/^()(- \*\*Fonte Original)/m', '- **Na prática:** ' . $r['pratica'] . "\n");
    $novos[$f] = $s;
}

// 2. Cópia dos rascunhos e lista do que entrou, para poder desfazer
@mkdir($bk . '/rascunhos', 0700, true);
foreach (array_merge(array_keys($novos), $fora) as $f) if (!copy($f, $bk . '/rascunhos/' . basename($f))) $falha('O backup falhou');
if (file_put_contents($bk . '/novos.txt', implode('', array_map(static fn(string $f): string => basename($f) . "\n", array_keys($novos)))) === false) $falha('O backup falhou');

// 3. Grava
foreach ($novos as $f => $s) {
    $alvo = $site . '/posts/' . basename($f);
    if (file_put_contents($alvo, $s, LOCK_EX) !== strlen($s) || !unlink($f)) $falha('Falha ao gravar ' . basename($f));
}
if ($fora && !is_dir($ras . '/descartados') && !mkdir($ras . '/descartados', 0700)) $falha('Falha ao criar a pasta de descartados');
foreach ($fora as $f) if (!rename($f, $ras . '/descartados/' . basename($f))) $falha('Falha ao separar ' . basename($f));
echo count($novos), ' ', count($fora), "\n";
