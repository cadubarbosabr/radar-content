<?php
// Prova do coletor: os erros já corrigidos não podem voltar.
// Uso: php rodar.php CAMINHO/radar-cron.php [casos.json]   Sai com 0 só se tudo passar. Não publica nem usa a rede.
$src = (string)file_get_contents($argv[1]);
$casos = json_decode((string)file_get_contents($argv[2] ?? __DIR__ . '/casos.json'), true);
if (!is_array($casos)) { echo "Lista de casos inválida.\n"; exit(2); }
// Carrega só as funções testadas, sem rodar o coletor
foreach (['radar_pt_br', 'radar_fix_terms', 'radar_topic_words', 'radar_topic_score', 'radar_topic_repeated'] as $f) {
    if (!preg_match('/^function ' . $f . '\(.*?^\}\n/ms', $src, $m)) { echo "Falta a função $f no coletor.\n"; exit(2); }
    eval($m[0]);
}
$erros = [];
$n = 0;
foreach ($casos['traducao'] as [$en, $pt, $certo]) {
    $n++;
    $saiu = radar_fix_terms($en, $pt);
    if ($saiu !== $certo) $erros[] = "Tradução: \"$pt\" virou \"$saiu\", e deveria ser \"$certo\"";
}
// Aplica a cada par a mesma nota, o mesmo corte e a mesma exceção que estão no coletor
$fundo = array_merge(...array_map(null, array_merge($casos['repetidas'], $casos['diferentes'])));
$freq = [];
foreach ($fundo as $t) foreach (radar_topic_words($t) as $w) $freq[$w] = ($freq[$w] ?? 0) + 1;
$passo = preg_match('/^    \$step = \'(.+)\';$/m', $src, $m) ? $m[1] : '/(?!)/';
$corte = preg_match('/>= (0\.\d+)\s*\n\s*&& !\(preg_match\(\$step/', $src, $m) ? (float)$m[1] : 0.0;
if ($corte === 0.0) { echo "Não achei a nota de corte das repetições.\n"; exit(2); }
foreach (['repetidas' => true, 'diferentes' => false] as $grupo => $esperado) {
    foreach ($casos[$grupo] as [$novo, $velho]) {
        $n++;
        $nota = radar_topic_score(radar_topic_words($novo), radar_topic_words($velho), $freq, 100);
        $repetida = $nota >= $corte && !(preg_match($passo, $novo) && !preg_match($passo, $velho));
        if ($repetida !== $esperado) $erros[] = ($esperado ? 'Repetição não barrada' : 'Notícia diferente barrada') . sprintf(' (nota %.2f): "%s" x "%s"', $nota, $novo, $velho);
    }
}
foreach ($erros as $e) echo "- $e\n";
echo $erros ? 'PROVA REPROVADA: ' . count($erros) . " de $n casos falharam.\n" : "PROVA APROVADA: $n casos.\n";
exit($erros ? 1 : 0);
