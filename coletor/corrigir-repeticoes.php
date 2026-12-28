<?php
// Terceira correção do coletor: não publica de novo a história que já saiu por outro veículo.
// Uso: php corrigir-repeticoes.php ENTRADA SAIDA   (a ENTRADA já precisa ter a correção da tradução)
$s = (string)file_get_contents($argv[1]);
if (strpos($s, 'function radar_topic_repeated') !== false) { echo "O coletor já tem a correção.\n"; exit(3); }
$troca = function (string $de, string $para) use (&$s): void {
    $n = substr_count($s, $de);
    if ($n !== 1) { fwrite(STDERR, "Trecho encontrado {$n} vezes: " . substr($de, 0, 90) . "\n"); exit(2); }
    $s = str_replace($de, $para, $s);
};

$troca("function radar_detect_category(array \$item): string\n", <<<'N'
/**
 * Palavras de um título já em português, para comparar histórias de veículos diferentes.
 *
 * @return list<string>
 */
function radar_topic_words(string $title): array
{
    static $stop = ['para', 'com', 'por', 'uma', 'que', 'dos', 'das', 'nos', 'nas', 'sobre', 'como', 'mais', 'mil', 'apos', 'diz', 'dizem', 'sao', 'tem', 'pelo', 'pela', 'seu', 'sua', 'seus', 'suas', 'ser', 'foi', 'nao', 'aos', 'entre', 'ate', 'quando', 'onde', 'esta', 'estao', 'pode', 'podem', 'poderia', 'segundo', 'agora', 'radar', 'the', 'and', 'isso', 'eles', 'ela', 'ele', 'sem', 'muito', 'todos', 'num', 'numa'];
    $t = preg_replace('/\s*\([^()]*\)\s*$/u', '', $title) ?? $title;
    $t = strtr(mb_strtolower($t, 'UTF-8'), ['á' => 'a', 'à' => 'a', 'â' => 'a', 'ã' => 'a', 'é' => 'e', 'ê' => 'e', 'í' => 'i', 'ó' => 'o', 'ô' => 'o', 'õ' => 'o', 'ú' => 'u', 'ü' => 'u', 'ç' => 'c']);
    $t = strtr($t, ['paises baixos' => 'holanda', 'reino unido' => 'reinounido', 'estados unidos' => 'eua', 'coreia do norte' => 'norte-coreano']);
    $t = preg_replace('/\b(violac\w+|vazament\w+|vaza\w*|invas\w+|expo[seru]\w*)\b/', 'vazam', $t) ?? $t;
    $out = [];
    foreach (preg_split('/[^a-z0-9.,]+/', $t) ?: [] as $w) {
        $w = trim($w, '.,');
        if (in_array($w, $stop, true) || strlen($w) < (ctype_digit($w) ? 2 : 3)) {
            continue;
        }
        $out[substr($w, 0, 5)] = true;
    }
    return array_map('strval', array_keys($out));
}

/**
 * Quanto dois títulos falam da mesma história, de 0 a 1. Palavra rara (nome, número) pesa mais;
 * palavra que aparece em muita notícia pesa pouco e nunca basta sozinha.
 *
 * @param array<string,int> $freq em quantos títulos recentes cada palavra aparece
 */
function radar_topic_score(array $a, array $b, array $freq, int $total): float
{
    static $common = ['vazam', 'dados', 'falha', 'explo', 'ataqu', 'hacke', 'model', 'lanca', 'lanco', 'novo', 'nova', 'novos', 'novas', 'milho', 'bilho', 'pesso', 'clien', 'usuar', 'conta', 'afeta', 'empre', 'segur', 'corri', 'criti', 'servi', 'siste', 'usand', 'usar', 'usam', 'permi', 'aberto', 'abert', 'codig', 'ferra', 'pesqu', 'infor', 'zero', 'execu', 'remot', 'vulne', 'supos', 'grupo', 'milha', 'finan', 'saude', 'antes', 'natal', 'linux', 'inici', 'acess', 'usado', 'ameac', 'alert', 'desco', 'revel', 'anunc', 'cisa', 'ranso', 'ciber', 'chama', 'afirm', 'contr', 'invas', 'autor', 'autom', 'agent', 'eua', 'china', 'chine'];
    $weight = static function (string $w) use ($freq, $total, $common): float {
        $idf = log(($total + 1) / (($freq[$w] ?? 0) + 0.5));
        return ($idf ** 2) * (in_array($w, $common, true) ? 0.25 : 1.0);
    };
    $shared = array_intersect($a, $b);
    if (count($shared) < 2 || array_diff($shared, $common) === []) {
        return 0.0;
    }
    $sum = static fn(array $ws): float => array_sum(array_map($weight, $ws));
    return $sum($shared) / max(0.001, sqrt($sum($a) * $sum($b)));
}

/**
 * A história já saiu nos últimos 4 dias, ou nesta coleta, por outro veículo? Devolve o título
 * publicado, ou '' se for novidade. Com $add, só registra o título como publicado.
 */
function radar_topic_repeated(string $title, string $postsDir, bool $add = false): string
{
    static $recent = null, $freq = [], $total = 0;
    if ($recent === null) {
        $recent = [];
        $limit = date('Y-m-d', time() - 4 * 86400);
        $month = date('Y-m-d', time() - 30 * 86400);
        foreach (glob($postsDir . '/20*.md') ?: [] as $file) {
            $day = substr(basename($file), 0, 10);
            if ($day < $month || !preg_match('/^title:\s*"(.+)"\s*$/m', (string)@file_get_contents($file, false, null, 0, 1500), $m)) {
                continue;
            }
            $words = radar_topic_words($m[1]);
            $total++;
            foreach ($words as $w) {
                $freq[$w] = ($freq[$w] ?? 0) + 1;
            }
            if ($day >= $limit) {
                $recent[] = [$m[1], $words];
            }
        }
    }
    $words = radar_topic_words($title);
    if ($add) {
        $recent[] = [$title, $words];
        return '';
    }
    // Desdobramento oficial (CISA, prisão, sanção, retaliação) é notícia nova, mesmo com o assunto repetido
    $step = '/\b(cisa|sanciona\w*|assina|assinou|retalia\w*|contramedidas|indicia\w*|pres[oa]s?|prende\w*|apreende\w*)\b/iu';
    foreach ($recent as [$old, $other]) {
        if (radar_topic_score($words, $other, $freq, max(100, $total)) >= 0.40
            && !(preg_match($step, $title) && !preg_match($step, $old))) {
            return $old;
        }
    }
    return '';
}

function radar_detect_category(array $item): string

N);
// Antes de baixar a imagem: compara o título já em português
$troca("        return ['engine' => 'sem-traducao', 'title' => \$title];\n    }\n", <<<'N'
        return ['engine' => 'sem-traducao', 'title' => $title];
    }
    $repeated = radar_topic_repeated($title, dirname($imagesDir) . '/posts');
    if ($repeated !== '') {
        return ['engine' => 'repetida', 'title' => $title, 'same_as' => $repeated];
    }

N);
$troca("    \$targetPath = \$POSTS_DIR . '/' . \$built['filename'];\n", <<<'N'
    if ($built['engine'] === 'repetida') {
        radar_log($HISTORY_DIR, "REPETIDA: {$built['title']} (já saiu: {$built['same_as']})");
        $repeatedCount = ($repeatedCount ?? 0) + 1;
        if (!$dryRun) {
            $state['seen'][$cand['url_hash']] = 'repetida';
            $state['seen'][$cand['title_hash']] = 'repetida';
        }
        if ($repeatedCount >= 20) {
            break; // não sobrecarrega o tradutor; a próxima coleta continua daqui
        }
        continue;
    }
    $targetPath = $POSTS_DIR . '/' . $built['filename'];

N);
$n = 0;
$s = str_replace("\$selectedTitleKw[] = \$candKw;\n", "\$selectedTitleKw[] = \$candKw;\n    radar_topic_repeated((string)\$built['title'], \$POSTS_DIR, true);\n", $s, $n);
if ($n !== 2) { fwrite(STDERR, "Registro dos títulos: {$n}\n"); exit(2); }
file_put_contents($argv[2], $s);
echo "Correção aplicada.\n";
