<?php
// Sexta correção do coletor: só notícia no ar barra repetição. Rascunho em espera cede o lugar à versão de outro site.
// Uso: php corrigir-espera.php ENTRADA SAIDA   (a ENTRADA já precisa ter o modo rascunho)
$s = (string)file_get_contents($argv[1]);
if (strpos($s, 'function radar_waiting_yields') !== false) { echo "O coletor já tem a correção.\n"; exit(3); }
$troca = function (string $de, string $para, int $vezes = 1) use (&$s): void {
    $n = substr_count($s, $de);
    if ($n !== $vezes) { fwrite(STDERR, "Trecho encontrado {$n} vezes: " . substr($de, 0, 90) . "\n"); exit(2); }
    $s = str_replace($de, $para, $s);
};
$troca(" * Notícias no ar e rascunhos à espera de tratamento: as duas contam como já publicadas na hora de barrar repetição.\n", " * Notícias no ar e rascunhos à espera. O rascunho só barra repetição quando radar_waiting_yields diz que não cede o lugar.\n");
$troca("/**\n * A mesma história brasileira já saiu nos últimos 4 dias, vinda de outro portal?\n */\n", <<<'N'
/**
 * O rascunho em espera cede o lugar a esta versão? Só se ela vier de outro site e de quem publicou a matéria:
 * agregador e Bloomberg bloqueiam a leitura, e a troca não ajudaria. Notícia no ar nunca cede.
 */
function radar_waiting_yields(string $file, string $link): bool
{
    if (basename(dirname($file)) !== 'rascunhos') {
        return false;
    }
    $site = static fn(string $u): string => preg_replace('/^(www|m|amp)\./', '', strtolower((string)parse_url($u, PHP_URL_HOST))) ?? '';
    preg_match('/\*\*Fonte Original.*\]\((https?:\/\/[^)\s]+)\)\s*$/m', (string)@file_get_contents($file), $m);
    $new = $site($link);
    return $new !== '' && $new !== $site($m[1] ?? '') && !in_array($new, ['news.google.com', 'techmeme.com', 'bloomberg.com'], true);
}

/**
 * A mesma história brasileira já saiu nos últimos 4 dias, vinda de outro portal?
 */

N);
// Vagas do Brasil: a mesma regra
$troca("                \$published[] = radar_story_words(\$m[1]);\n", "                \$published[] = [radar_story_words(\$m[1]), \$file];\n");
$troca("    foreach (\$published as \$other) {\n        if (radar_same_story(\$words, \$other)) {", "    foreach (\$published as [\$other, \$file]) {\n        if (radar_same_story(\$words, \$other) && !radar_waiting_yields(\$file, (string)\$item['link'])) {");
// Comparação por assunto
$troca(" * publicado, ou '' se for novidade. Com \$add, só registra o título como publicado.\n", " * publicado, ou '' se for novidade. Com \$add, só registra o título como publicado.\n * \$waiting recebe os rascunhos em espera da mesma história, que cedem o lugar a esta versão.\n");
$troca('function radar_topic_repeated(string $title, string $postsDir, bool $add = false): string', 'function radar_topic_repeated(string $title, string $postsDir, bool $add = false, string $link = \'\', array &$waiting = []): string');
$troca("                \$recent[] = [\$m[1], \$words];\n", "                \$recent[] = [\$m[1], \$words, \$file];\n");
$troca("        \$recent[] = [\$title, \$words];\n", "        \$recent[] = [\$title, \$words, ''];\n");
$troca("    foreach (\$recent as [\$old, \$other]) {\n", "    \$waiting = [];\n    foreach (\$recent as [\$old, \$other, \$file]) {\n");
$troca("            && !(preg_match(\$step, \$title) && !preg_match(\$step, \$old))) {\n            return \$old;\n", "            && !(preg_match(\$step, \$title) && !preg_match(\$step, \$old))) {\n            if (radar_waiting_yields(\$file, \$link)) {\n                \$waiting[] = \$file;\n                continue;\n            }\n            return \$old;\n");
$troca("    \$repeated = radar_topic_repeated(\$title, dirname(\$imagesDir) . '/posts');\n", "    \$waiting = [];\n    \$repeated = radar_topic_repeated(\$title, dirname(\$imagesDir) . '/posts', false, (string)\$item['link'], \$waiting);\n");
$troca("        'engine' => \$loc['engine'],\n    ];\n}\n\n/**\n * Busca múltiplos feeds", "        'engine' => \$loc['engine'],\n        'replaces' => \$waiting,\n    ];\n}\n\n/**\n * Busca múltiplos feeds");
// A troca só acontece com o rascunho novo já gravado. O antigo vai para descartados, não é apagado
$troca("    \$state['seen'][\$cand['url_hash']] = \$built['filename'];\n", <<<'N'
    foreach ($built['replaces'] as $old) {
        $away = $DRAFTS_DIR . '/descartados';
        if ($old === $targetPath || !is_file($old) || (!is_dir($away) && !@mkdir($away, 0700))) {
            continue;
        }
        if (@rename($old, $away . '/' . basename($old))) {
            radar_log($HISTORY_DIR, "TROCADA: {$built['title']} (no lugar do rascunho em espera " . basename($old) . ')');
        }
    }

    $state['seen'][$cand['url_hash']] = $built['filename'];

N);
file_put_contents($argv[2], $s);
echo "Correção aplicada.\n";
