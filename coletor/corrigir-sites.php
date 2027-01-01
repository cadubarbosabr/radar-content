<?php
// Oitava correção do coletor: site que recusa a leitura da matéria ajuda a medir a importância do assunto, mas não gera rascunho.
// Uso: php corrigir-sites.php ENTRADA SAIDA   (a ENTRADA já precisa ter a regra de GoodNews)
$s = (string)file_get_contents($argv[1]);
if (strpos($s, 'function radar_unreadable_site') !== false) { echo "O coletor já tem a correção.\n"; exit(3); }
$troca = function (string $de, string $para) use (&$s): void {
    $n = substr_count($s, $de);
    if ($n !== 1) { fwrite(STDERR, "Trecho encontrado {$n} vezes: " . substr($de, 0, 90) . "\n"); exit(2); }
    $s = str_replace($de, $para, $s);
};
$troca("/**\n * O rascunho em espera cede o lugar a esta versão?", <<<'N'
/**
 * O site recusa a leitura da matéria? Sem ela, a notícia nunca passa no validador e só ocuparia uma vaga.
 */
function radar_unreadable_site(string $link): bool
{
    $host = strtolower((string)parse_url($link, PHP_URL_HOST));
    return (bool)preg_match('/(^|\.)(techmeme\.com|theinformation\.com|tecnoblog\.net|bloomberg\.com)$/', $host);
}

/**
 * O rascunho em espera cede o lugar a esta versão?
N);
// Depois do consenso, para o site continuar contando na importância do assunto
$troca("    \$item['score'] = \$score;\n    \$candidates[] = \$item;\n", <<<'N'
    if (radar_unreadable_site((string)$item['link'])) {
        $unreadable = ($unreadable ?? 0) + 1;
        continue;
    }
    $item['score'] = $score;
    $candidates[] = $item;

N);
$troca("sinais de ALTO IMPACTO.\");\n", "sinais de ALTO IMPACTO.\");\nradar_log(\$HISTORY_DIR, 'Fora das vagas, por virem de site que recusa a leitura: ' . (\$unreadable ?? 0) . '.');\n");
file_put_contents($argv[2], $s);
echo "Correção aplicada.\n";
