<?php
/**
 * Regra própria da seção GoodNews no coletor (scripts/radar-cron.php).
 * - Adiciona 4 fontes RSS diretas e validadas (3 EN com tradução automática para PT-BR + 1 PT-BR nativa).
 * - Dá precedência própria para GoodNews (sem perder para Cyber, Financial ou Consulting).
 * - Filtra notícias negativas e listas/mensagens genéricas.
 * - Reserva 1 vaga por coleta para GoodNews (no mesmo molde de $brQuota), devolvendo a vaga se não houver candidata válida.
 *
 * Uso: php corrigir-goodnews.php ENTRADA SAIDA
 * Só faz trocas pontuais: cada trecho precisa existir exatamente uma vez, senão para sem gravar.
 */
[$_, $in, $out] = $argv;
$s = str_replace("\r\n", "\n", (string)file_get_contents($in));
if (str_contains($s, 'function radar_is_goodnews')) {
    fwrite(STDERR, "O coletor já tem a regra própria de GoodNews.\n");
    exit(3);
}
$troca = static function (string $a, string $b) use (&$s): void {
    if (($n = substr_count($s, $a)) !== 1) {
        fwrite(STDERR, "Trecho encontrado {$n} vezes: " . substr(trim($a), 0, 70) . "\n");
        exit(2);
    }
    $s = str_replace($a, $b, $s);
};

// 1. Fontes dedicadas a GoodNews (3 em inglês traduzidas automaticamente para PT-BR + 1 nativa em PT-BR)
$troca(
    "        ['id' => 'gnbr-seguranca', 'name' => 'Google Notícias', 'url' => \$gnBr('(\"vazamento de dados\" OR ransomware OR \"ataque hacker\" OR \"ataque cibernético\" OR \"chaves Pix\") Brasil'), 'lang' => 'pt', 'default_category' => 'Cyber', 'weight' => 11, 'region' => 'BR'],\n",
    <<<'P'
        ['id' => 'gnbr-seguranca', 'name' => 'Google Notícias', 'url' => $gnBr('("vazamento de dados" OR ransomware OR "ataque hacker" OR "ataque cibernético" OR "chaves Pix") Brasil'), 'lang' => 'pt', 'default_category' => 'Cyber', 'weight' => 11, 'region' => 'BR'],

        // GoodNews: fontes diretas para permitir leitura da matéria original; as em EN são traduzidas para PT-BR pelo coletor
        ['id' => 'sonoticiaboa', 'name' => 'Só Notícia Boa', 'url' => 'https://www.sonoticiaboa.com.br/feed/', 'lang' => 'pt', 'default_category' => 'GoodNews', 'weight' => 11, 'goodnews_feed' => true],
        ['id' => 'goodnewsnetwork', 'name' => 'Good News Network', 'url' => 'https://www.goodnewsnetwork.org/feed/', 'lang' => 'en', 'default_category' => 'GoodNews', 'weight' => 11, 'goodnews_feed' => true],
        ['id' => 'sciencedaily-health', 'name' => 'ScienceDaily', 'url' => 'https://www.sciencedaily.com/rss/health_medicine.xml', 'lang' => 'en', 'default_category' => 'GoodNews', 'weight' => 12, 'goodnews_feed' => true],
        ['id' => 'optimistdaily', 'name' => 'The Optimist Daily', 'url' => 'https://www.optimistdaily.com/feed/', 'lang' => 'en', 'default_category' => 'GoodNews', 'weight' => 10, 'goodnews_feed' => true],

P
);

// 2. Constante de bloqueio negativo/ruído + função radar_is_goodnews()
$troca(
    "const RADAR_GOODNEWS = '/\\b(cancer|câncer|vaccines?|vacinas?|blind|deaf|paralyzed|disabilit\\w+|accessibility|acessibilidade|alzheimer|rare diseases?|doenças raras|saves? lives|salva vidas|early detection|detecção precoce|clean energy|energia limpa|reforest\\w+|desmatamento)\\b/u';\n",
    <<<'P'
const RADAR_GOODNEWS = '/\b(cancer|câncer|vaccines?|vacinas?|blind|deaf|paralyzed|disabilit\w+|accessibility|acessibilidade|alzheimer|rare diseases?|doenças raras|saves? lives|salva vidas|early detection|detecção precoce|clean energy|energia limpa|reforest\w+|desmatamento)\b/u';
const RADAR_GOODNEWS_NEG = '/\b(lawsuit|sues?|deaths?|dies|mort\w+|processo|fraud\w*|crime|preso|presa|detid[oa]|assassin\w*|guerra|hor[oó]scop\w*|mensagens? de|frases? de|para compartilhar|promo[çc][aã]o|desconto|black friday)\b/iu';

/**
 * A notícia é candidata válida para a seção GoodNews?
 * Aceita fontes dedicadas (goodnews_feed) ou temas positivos de RADAR_GOODNEWS, barrando ruído e notícias negativas.
 */
function radar_is_goodnews(array $item): bool
{
    $title = mb_strtolower((string)($item['title'] ?? ''), 'UTF-8');
    if ($title === '' || preg_match(RADAR_GOODNEWS_NEG, $title)) {
        return false;
    }
    if (!empty($item['feed']['goodnews_feed'])) {
        return true;
    }
    return (bool)preg_match(RADAR_GOODNEWS, $title);
}

P
);

// 3. Precedência própria na detecção de categoria (não perde para Cyber, Financial ou Consulting)
$troca(
    "    if ((\$item['feed']['lang'] ?? '') === 'pt') {\n        \$item['paragraphs'] = array_slice(\$item['paragraphs'], 0, 1); // há fontes que mandam o texto inteiro\n        \$item['categories'] = [];\n    }\n",
    <<<'P'
    if (($item['feed']['lang'] ?? '') === 'pt') {
        $item['paragraphs'] = array_slice($item['paragraphs'], 0, 1); // há fontes que mandam o texto inteiro
        $item['categories'] = [];
    }
    if (!empty($item['feed']['goodnews_feed']) && radar_is_goodnews($item)) {
        return 'GoodNews';
    }

P
);

// 4. Filtro editorial contra listas/mensagens genéricas e notícias negativas nos feeds GoodNews
$troca(
    "    if ((\$item['feed']['region'] ?? '') === 'BR' && !radar_is_brazil(\$item) && radar_detect_category(\$item) !== 'Consulting') {\n        return 0; // assunto global: as fontes internacionais já cobrem\n    }\n",
    <<<'P'
    if (!empty($item['feed']['goodnews_feed']) && !radar_is_goodnews($item)) {
        return -100; // notícia negativa ou lista/mensagem genérica em fonte GoodNews
    }
    if (($item['feed']['region'] ?? '') === 'BR' && !radar_is_brazil($item) && radar_detect_category($item) !== 'Consulting') {
        return 0; // assunto global: as fontes internacionais já cobrem
    }

P
);

// 5. Vaga reservada (1 por coleta) para GoodNews, sem disputar score com Cyber/AI
$troca(
    "\$queue = array_merge(array_map(static fn(array \$c): array => \$c + ['br_slot' => true], \$brList), \$candidates);\n\nforeach (\$queue as \$cand) {\n    if (\$published >= \$maxPerRun) {\n        break;\n    }\n    if (isset(\$cand['br_slot']) && \$brTaken >= \$brQuota) {\n        continue;\n    }\n",
    <<<'P'
// Vaga própria de GoodNews: 1 por coleta. Se não houver candidata válida, volta para as demais.
$gnQuota = 1;
$gnTaken = 0;
$gnList = array_values(array_filter($candidates, 'radar_is_goodnews'));
usort($gnList, static fn(array $a, array $b): int => $b['score'] <=> $a['score']);
$queue = array_merge(
    array_map(static fn(array $c): array => $c + ['gn_slot' => true], $gnList),
    array_map(static fn(array $c): array => $c + ['br_slot' => true], $brList),
    $candidates
);

foreach ($queue as $cand) {
    if ($published >= $maxPerRun) {
        break;
    }
    if (isset($cand['gn_slot']) && $gnTaken >= $gnQuota) {
        continue;
    }
    if (isset($cand['br_slot']) && $brTaken >= $brQuota) {
        continue;
    }

P
);

$troca(
    "        \$brTaken += isset(\$cand['br_slot']) ? 1 : 0;\n        \$usedSources[\$cand['feed']['id']] = true;\n        \$selectedTitleKw[] = \$candKw;\n        continue;\n",
    "        \$gnTaken += isset(\$cand['gn_slot']) ? 1 : 0;\n        \$brTaken += isset(\$cand['br_slot']) ? 1 : 0;\n        \$usedSources[\$cand['feed']['id']] = true;\n        \$selectedTitleKw[] = \$candKw;\n        continue;\n"
);

$troca(
    "    \$published++;\n    \$brTaken += isset(\$cand['br_slot']) ? 1 : 0;\n    \$usedSources[\$cand['feed']['id']] = true;\n    \$selectedTitleKw[] = \$candKw;\n\n",
    "    \$published++;\n    \$gnTaken += isset(\$cand['gn_slot']) ? 1 : 0;\n    \$brTaken += isset(\$cand['br_slot']) ? 1 : 0;\n    \$usedSources[\$cand['feed']['id']] = true;\n    \$selectedTitleKw[] = \$candKw;\n\n"
);

file_put_contents($out, $s);
echo "Correção aplicada: regra própria de GoodNews instalada.\n";
