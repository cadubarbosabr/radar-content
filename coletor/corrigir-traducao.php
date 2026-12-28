<?php
// Segunda correção do coletor: tradução, resumo das notícias brasileiras e buscas abertas.
// Uso: php corrigir-traducao.php ENTRADA SAIDA   (a ENTRADA já precisa ter a correção do Brasil)
$s = (string)file_get_contents($argv[1]);
if (strpos($s, 'function radar_fix_terms') !== false) { echo "O coletor já tem a correção.\n"; exit(3); }
$troca = function (string $de, string $para) use (&$s): void {
    $n = substr_count($s, $de);
    if ($n !== 1) { fwrite(STDERR, "Trecho encontrado {$n} vezes: " . substr($de, 0, 90) . "\n"); exit(2); }
    $s = str_replace($de, $para, $s);
};

// 1. Tradução
$troca('function radar_translate_nmt_pt(string $text): string
{
    $text = trim($text);
    if ($text === \'\') {
        return \'\';
    }
', <<<'N'
/**
 * Desfaz os erros conhecidos da tradução automática. Cada troca só vale quando o termo
 * original está no texto em inglês, para não mexer em frases que estavam certas.
 */
function radar_fix_terms(string $en, string $pt): string
{
    $pt = preg_replace('/[\x{200B}-\x{200D}\x{FEFF}]/u', '', $pt) ?? $pt;
    $rules = [
        // termo em inglês => [[padrão em português, correção], ...]
        '/\bcrypto\b/i' => [['/\bcriptografias?\b/iu', 'criptomoedas']],
        '/\bstart-?ups?\b(?! (time|script|process|screen|sequence))/i' => [['/\binicializações\b/iu', 'startups'], ['/\binicialização\b/iu', 'startup']],
        '/\bzero-days?\b/i' => [['/\bdois dias zero (?=\p{Lu})/u', 'duas falhas zero-day do '], ['/\bdois dias zero\b/iu', 'duas falhas zero-day'], ['/\bde dias? zero\b/iu', 'zero-day'], ['/\bdias zero\b/iu', 'falhas zero-day'], ['/\bum dia zero\b/iu', 'uma falha zero-day'], ['/\boutro dia zero\b/iu', 'outra falha zero-day'], ['/\bdia zero\b/iu', 'zero-day']],
        '/\bheadless\b/i' => [['/\bsem cabeça\b/iu', 'sem interface gráfica']],
        '/\bharness(es)?\b/i' => [['/\b(chicotes?|arreios?|arneses|arnês)\b/iu', 'harness']],
        '/\bunsealed\b/i' => [['/\bnão selad([oa])s?\b/iu', 'tornad$1 públic$1']],
        '/\bthrottled\b/i' => [['/\bestrangulou\b/iu', 'limitou']],
        '/\bgo(es|ing)? rogue\b/i' => [['/\bse tornem desonestos\b/iu', 'saiam do controle']],
        '/\bmodel cards?\b/i' => [['/\bplacas? (de )?modelo\b/iu', 'ficha técnica']],
        '/\bAnthropic\b/' => [['/\b([OA] )?Antrópic([oa])\b/u', 'Anthropic'], ['/\bantrópic[oa]s?\b/iu', 'da Anthropic']],
        '/\bClaude Code\b/' => [['/\bcódigo (do )?Claude\b/iu', 'Claude Code'], ['/\bClaude código\b/iu', 'Claude Code']],
        '/\bGemini\b/' => [['/\bGêmeos\b/u', 'Gemini']],
        '/\bPerplexity\b/' => [['/\bPerplexidade\b/iu', 'Perplexity']],
        '/\bCopilot\b/' => [['/\bcopiloto\b/iu', 'Copilot']],
        '/\bSonnet\b/' => [['/\bSoneto\b/iu', 'Sonnet']],
        '/\bMythos\b/' => [['/\bMitos\b/u', 'Mythos']],
        '/\bFable\b/' => [['/\bFábula\b/u', 'Fable']],
        '/\b1Password\b/' => [['/\b1\. ?O hack de senha\b/iu', 'O hack do 1Password'], ['/\b1 ?senha\b/iu', '1Password']],
    ];
    foreach ($rules as $term => $fixes) {
        if (preg_match($term, $en)) {
            foreach ($fixes as [$bad, $good]) {
                $pt = preg_replace($bad, $good, $pt) ?? $pt;
            }
        }
    }
    return $pt;
}

/**
 * Traduz título, fato e contexto de uma vez (menos pedidos, menos bloqueio do tradutor).
 * Tenta duas vezes. Devolve null se falhar, para a notícia não sair em inglês.
 *
 * @param list<string> $texts
 * @return list<string>|null
 */
function radar_translate_all(array $texts): ?array
{
    $clean = array_map(static fn(string $t): string => trim(preg_replace('/\s+/u', ' ', $t) ?? $t), $texts);
    for ($try = 0; $try < 2; $try++) {
        if ($try > 0) {
            sleep(2);
        }
        $out = preg_split('/\s*\n\s*/u', radar_translate_nmt_pt(implode("\n", $clean))) ?: [];
        if (count($out) !== count($clean)) {
            // As linhas se misturaram: traduz uma por uma
            $out = array_map('radar_translate_nmt_pt', $clean);
        }
        // Título longo devolvido igual ao original = o tradutor não respondeu
        if ($out[0] !== $clean[0] || str_word_count($clean[0]) < 5) {
            return array_map('radar_fix_terms', $clean, $out);
        }
    }
    return null;
}

function radar_translate_nmt_pt(string $text): string
{
    $text = trim($text);
    if ($text === '') {
        return '';
    }
N);
$troca('    $titlePt = $isEn ? radar_translate_nmt_pt($rawTitle) : $rawTitle;
    $factPt = $isEn ? radar_translate_nmt_pt($rawFact) : $rawFact;
    $contextPt = ($isEn && $rawContext !== \'\') ? radar_translate_nmt_pt($rawContext) : $rawContext;
', <<<'N'
    $texts = array_values(array_filter([$rawTitle, $rawFact, $rawContext], static fn(string $t): bool => trim($t) !== ''));
    $done = $isEn ? radar_translate_all($texts) : $texts;
    if ($done === null) {
        return ['title' => $rawTitle, 'fact' => $rawFact, 'context' => $rawContext, 'insight' => '', 'engine' => 'sem-traducao'];
    }
    $titlePt = (string)array_shift($done);
    $factPt = trim($rawFact) !== '' ? (string)array_shift($done) : '';
    $contextPt = trim($rawContext) !== '' ? (string)array_shift($done) : '';

N);
// Sem tradução, a notícia fica para a próxima coleta (não é marcada como vista)
$troca('    $catSlug = strtolower($category);
    $titleSlug = radar_slugify($title);', '    if ($loc[\'engine\'] === \'sem-traducao\') {
        return [\'engine\' => \'sem-traducao\', \'title\' => $title];
    }

    $catSlug = strtolower($category);
    $titleSlug = radar_slugify($title);');
$troca('    $built = radar_build_markdown($cand, $IMAGES_DIR, $RADAR_CFG, $dryRun);
', '    if (($untranslated ?? 0) >= 3 && ($cand[\'feed\'][\'lang\'] ?? \'en\') !== \'pt\') {
        continue; // tradutor fora do ar: não insiste nesta coleta
    }
    $built = radar_build_markdown($cand, $IMAGES_DIR, $RADAR_CFG, $dryRun);
    if ($built[\'engine\'] === \'sem-traducao\') {
        $untranslated = ($untranslated ?? 0) + 1;
        radar_log($HISTORY_DIR, "ADIADO (tradutor não respondeu): {$built[\'title\']}");
        continue;
    }
');

// 2. Portais brasileiros direto na fonte, com resumo e imagem
$novos = '';
foreach ([
    ['g1tec', 'g1', 'https://g1.globo.com/rss/g1/tecnologia/', 'Technology', 13],
    ['g1economia', 'g1', 'https://g1.globo.com/rss/g1/economia/', 'Business', 12],
    ['folhatec', 'Folha de S.Paulo', 'https://feeds.folha.uol.com.br/tec/rss091.xml', 'Technology', 13],
    ['estadaoeconomia', 'Estadão', 'https://www.estadao.com.br/arc/outboundfeeds/feeds/rss/sections/economia/?outputType=xml', 'Business', 12],
    ['valor', 'Valor Econômico', 'https://pox.globo.com/rss/valor/', 'Business', 13],
    ['agenciabrasil', 'Agência Brasil', 'https://agenciabrasil.ebc.com.br/rss/economia/feed.xml', 'Business', 12],
    ['olhardigital', 'Olhar Digital', 'https://olhardigital.com.br/feed/', 'Technology', 11],
] as [$id, $nome, $url, $cat, $peso]) {
    $novos .= "        ['id' => '$id', 'name' => '$nome', 'url' => '$url', 'lang' => 'pt', 'default_category' => '$cat', 'weight' => $peso, 'region' => 'BR', 'geral' => true],\n";
}
$troca("        ['id' => 'gnbr-regulacao',", $novos . "        ['id' => 'gnbr-regulacao',");

// 3. Buscas abertas do Google Notícias em inglês: só veículos conhecidos; tira o nome do veículo do título
$troca('const RADAR_BR_OUTLETS = ', <<<'N'
const RADAR_OPEN_SEARCHES = ['deepseek', 'tesla', 'spacex'];
const RADAR_EN_OUTLETS = '/^(reuters|bloomberg|associated press|ap news|the new york times|nyt|the wall street journal|wsj|financial times|the economist|the washington post|cnbc|cnn|bbc|the guardian|npr|forbes|fortune|business insider|axios|politico|time|nikkei asia|south china morning post|techcrunch|the verge|wired|ars technica|mit technology review|ieee spectrum|the register|zdnet|cnet|engadget|venturebeat|tom\'s hardware|spacenews|space\.com|nasa|electrek|teslarati|deepseek|tesla|spacex|semafor|rest of world|the information|scmp)\b/iu';

const RADAR_BR_OUTLETS = 
N . '');
$s = str_replace("const RADAR_BR_OUTLETS = \n", 'const RADAR_BR_OUTLETS = ', $s);
$troca('            $rawSummary = mb_strlen($content, \'UTF-8\') > mb_strlen($desc, \'UTF-8\') ? $content : $desc;
            $paragraphs = radar_clean_html_to_paragraphs($rawSummary);
            if (', <<<'N'
            if (($feed['region'] ?? '') !== 'BR' && isset($item->source) && str_contains((string)$feed['url'], 'news.google.com')) {
                $veiculo = trim((string)$item->source);
                if (in_array($feed['id'], RADAR_OPEN_SEARCHES, true)) {
                    if (!preg_match(RADAR_EN_OUTLETS, $veiculo)) {
                        continue;
                    }
                    $feed['name'] = $veiculo;
                }
                if ($veiculo !== '' && str_ends_with($title, ' - ' . $veiculo)) {
                    $title = trim(substr($title, 0, -strlen(' - ' . $veiculo)));
                }
                $desc = $title; // o Google Notícias não traz resumo
            }
            $rawSummary = mb_strlen($content, 'UTF-8') > mb_strlen($desc, 'UTF-8') ? $content : $desc;
            if (($feed['region'] ?? '') === 'BR') {
                $rawSummary = radar_br_body($rawSummary);
            }
            $paragraphs = radar_clean_html_to_paragraphs($rawSummary);
            if (
N . '');
$s = str_replace("            if (\n\$paragraphs", '            if ($paragraphs', $s);
// Texto limpo dos portais brasileiros: sem legenda, crédito de foto nem chamadas no fim
$troca('function radar_clean_html_to_paragraphs(string $html): array', <<<'N'
function radar_br_body(string $html): string
{
    if (!str_contains($html, 'glbimg.com')) {
        return preg_replace('/Leia mais \(\d\d\/\d\d\/\d{4} - \d\dh\d\d\)/u', '', $html) ?? $html;
    }
    $text = str_replace(']]>', '', preg_replace('/<img[^>]*>|<br\s*\/?>/i', ' ', $html) ?? $html);
    $text = preg_split('/🗒|Tem alguma sugestão de reportagem|Vídeos? em alta|LEIA (TAMBÉM|MAIS)/u', $text)[0] ?? $text;
    $lines = array_values(array_filter(array_map('trim', explode("\n", $text)), static fn(string $l): bool => $l !== ''));
    // Legenda e crédito vêm nas primeiras linhas, e o crédito não termina com ponto
    for ($i = min(2, count($lines) - 2); $i >= 0; $i--) {
        if (!preg_match('/[.!?:"”]\s*$/u', strip_tags($lines[$i]))) {
            $lines = array_slice($lines, $i + 1);
            break;
        }
    }
    return '<p>' . implode('</p><p>', $lines) . '</p>';
}

function radar_clean_html_to_paragraphs(string $html): array
N . '');
$troca("            // Extração de imagem no RSS\n", "            if ((\$feed['region'] ?? '') === 'BR') {\n                \$paragraphs = array_slice(\$paragraphs, 0, 2); // o texto inteiro inflava a pontuação\n            }\n\n            // Extração de imagem no RSS\n");
$troca("            \$cats = [];\n            foreach (\$item->category as \$cat) {", "            if (str_contains(\$imageUrl, 'logo-agenciabrasil')) {\n                \$imageUrl = ''; // usa a foto da própria matéria\n            }\n\n            \$cats = [];\n            foreach (\$item->category as \$cat) {");

// 4. Portais de assunto geral só entram com tema do Radar; item sem resumo perde pontos
$troca("    // 2. Blogs corporativos precisam provar", <<<'N'
    if ($isPt && preg_match('/^(o que fazer|como |veja |saiba |entenda|confira |conheça )|\?/u', $title)) {
        return 0; // serviço, tutorial e opinião
    }
    if (!empty($item['feed']['geral']) && !preg_match('/\b(ia|inteligência artificial|data ?centers?|chips?|semicondutor\w*|cibern\w+|cibersegurança|hackers?|ransomware|vazamentos?|vaza|dados|pix|drex|fintechs?|open finance|criptomoedas?|bitcoin|stablecoins?|lgpd|anpd|big techs?|redes sociais|plataformas digitais|software|nuvem|5g|6g|satélites?|telecom\w*|startups?|biometria|reconhecimento facial|deepfakes?|openai|anthropic|google|meta|microsoft|amazon|nvidia|apple|tiktok|whatsapp|nubank|marco legal|eca digital)\b/u', $title)) {
        return 0;
    }

    // 2. Blogs corporativos precisam provar
N . '');
$s = str_replace("provar\n impacto", 'provar impacto', $s);
$troca("    \$score = (int)\$item['feed']['weight'];\n", "    \$score = (int)\$item['feed']['weight'];\n    if (trim((string)\$item['paragraphs'][0]) === trim((string)\$item['title'])) {\n        \$score -= 12; // só o título: prefere quem traz resumo\n    }\n");

// 5. Mesma história em outra coleta: compara o começo das palavras (adiada = adia); no máximo 4 em 10 do Brasil
$troca("    return array_values(array_unique(\$words));\n}\n\n/**\n * A mesma história", "    return array_values(array_unique(array_merge(\$pl, array_map(static fn(string \$w): string => substr(\$w, 0, 4), \$words))));\n}\n\nfunction radar_same_story(array \$a, array \$b): bool\n{\n    \$common = array_intersect(\$a, \$b);\n    return count(\$common) >= 3 || in_array('#pl-ia', \$common, true);\n}\n\n/**\n * A mesma história");
$troca("    \$words = array_filter(preg_split('/[^a-z0-9]+/', \$text)", "    // O projeto de lei da IA aparece com vários nomes: conta como um assunto só\n    \$pl = preg_match('/\\b(pl (de|da) ia|pl 2338|marco legal da (ia|inteligencia)|(regulacao|regulamentacao) da (ia|inteligencia))\\b/', \$text) ? ['#pl-ia'] : [];\n    \$words = array_filter(preg_split('/[^a-z0-9]+/', \$text)");
$troca("        if (count(array_intersect(\$words, \$other)) >= 3) {", "        if (radar_same_story(\$words, \$other)) {");
$troca("    if (isset(\$cand['br_slot']) && \$brTaken >= \$brQuota) {\n        continue;\n    }\n", "    if (isset(\$cand['br_slot']) && \$brTaken >= \$brQuota) {\n        continue;\n    }\n    \$isBr = radar_is_brazil(\$cand);\n    if (\$isBr && ((\$brTotal ?? 0) >= 2 * \$brQuota || (isset(\$cand['br_slot']) && \$cand['score'] < 50))) {\n        continue;\n    }\n    \$brWords = \$isBr ? radar_story_words((string)\$cand['title']) : [];\n    foreach (\$brChosen ?? [] as \$other) {\n        if (\$isBr && radar_same_story(\$brWords, \$other)) {\n            continue 2;\n        }\n    }\n");
$n = 0;
$s = str_replace("    \$brTaken += isset(\$cand['br_slot']) ? 1 : 0;\n", "    \$brTaken += isset(\$cand['br_slot']) ? 1 : 0;\n        \$brTotal = (\$brTotal ?? 0) + (\$isBr ? 1 : 0);\n        if (\$isBr) {\n            \$brChosen[] = \$brWords;\n        }\n", $s, $n);
if ($n !== 2) { fwrite(STDERR, "Contagem do Brasil: {$n}\n"); exit(2); }
file_put_contents($argv[2], $s);
echo "Correção aplicada.\n";
