<?php
// Prova do coletor: os erros já corrigidos não podem voltar.
// Uso: php rodar.php CAMINHO/radar-cron.php [casos.json]   Sai com 0 só se tudo passar. Não publica nem usa a rede.
$src = (string)file_get_contents($argv[1]);
$casos = json_decode((string)file_get_contents($argv[2] ?? __DIR__ . '/casos.json'), true);
if (!is_array($casos)) { echo "Lista de casos inválida.\n"; exit(2); }
// Carrega só as funções testadas, sem rodar o coletor
foreach (['radar_pt_br', 'radar_fix_terms', 'radar_topic_words', 'radar_topic_score', 'radar_known_posts', 'radar_waiting_yields', 'radar_topic_repeated', 'radar_unreadable_site'] as $f) {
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
// Rascunho em espera cede o lugar à versão de outro site; notícia no ar sempre barra.
// Cada caso usa uma cópia das funções, porque o coletor guarda a lista de títulos na memória.
date_default_timezone_set('America/Sao_Paulo');
$funcoes = '';
foreach (['radar_known_posts', 'radar_waiting_yields', 'radar_topic_words', 'radar_topic_score', 'radar_topic_repeated'] as $f) {
    preg_match('/^function ' . $f . '\(.*?^\}\n/ms', $src, $m);
    $funcoes .= $m[0];
}
foreach ($casos['espera'] as [$novo, $link, $velho, $linkVelho, $esperado]) {
    $n++;
    $base = sys_get_temp_dir() . '/prova-' . bin2hex(random_bytes(5));
    mkdir("$base/site/posts", 0700, true);
    mkdir("$base/rascunhos");
    $arq = $base . ($linkVelho === '' ? '/site/posts/' : '/rascunhos/') . date('Y-m-d') . '-0000-rdc-caso.md';
    file_put_contents($arq, "---\ntitle: \"$velho\"\n---\n- **Fonte Original (hoje):** [Ler]($linkVelho)\n");
    eval("namespace caso$n;\n" . $funcoes);
    $troca = [];
    $r = ("caso$n\\radar_topic_repeated")($novo, "$base/site/posts", false, $link, $troca);
    $saiu = $r !== '' ? 'barra' : ($troca ? 'troca' : 'nova');
    if ($saiu !== str_replace('no ar: ', '', $esperado)) $erros[] = "Espera: \"$novo\" deu \"$saiu\", e deveria dar \"$esperado\"";
    unlink($arq); rmdir("$base/rascunhos"); rmdir("$base/site/posts"); rmdir("$base/site"); rmdir($base);
}
// Site que recusa a leitura não gera rascunho; nome parecido não conta
foreach ($casos['bloqueados'] as [$link, $esperado]) {
    $n++;
    if (radar_unreadable_site($link) !== $esperado) $erros[] = "Site: $link deveria " . ($esperado ? 'ficar fora das vagas' : 'poder gerar rascunho');
}
foreach ($erros as $e) echo "- $e\n";
echo $erros ? 'PROVA REPROVADA: ' . count($erros) . " de $n casos falharam.\n" : "PROVA APROVADA: $n casos.\n";
exit($erros ? 1 : 0);
