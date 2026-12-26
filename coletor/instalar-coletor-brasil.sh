#!/bin/bash
# Ensina o coletor do Radar a capturar notícias do Brasil.
# Faz backup, corrige uma cópia, simula uma coleta sem publicar e só então troca o arquivo.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
CRON="$SITE/scripts/radar-cron.php"
NOVO="$SITE/scripts/radar-cron-novo-$$.php"
FIX="$(mktemp)"; SAIDA="$(mktemp)"
limpar() { rm -f "$FIX" "$SAIDA" "$NOVO"; }
trap limpar EXIT
parar() { echo "PAROU: $1 O coletor atual não foi alterado."; exit 1; }
[ -f "$CRON" ] || parar "não achei o coletor em $CRON."
php -r 'exit(PHP_VERSION_ID >= 80000 ? 0 : 1);' || parar "o PHP deste terminal é antigo demais."
cat > "$FIX" <<'FIM_DA_CORRECAO'
<?php
/**
 * Ensina o coletor (scripts/radar-cron.php) a capturar o Brasil.
 * Uso: php corrigir-coletor.php ENTRADA SAIDA
 * Só faz trocas pontuais: cada trecho precisa existir exatamente uma vez, senão para sem gravar.
 */
[$_, $in, $out] = $argv;
$s = str_replace("\r\n", "\n", (string)file_get_contents($in));
if (str_contains($s, 'radar_is_brazil')) { fwrite(STDERR, "O coletor já tem a correção.\n"); exit(3); }
$troca = static function (string $a, string $b) use (&$s): void {
    if (($n = substr_count($s, $a)) !== 1) { fwrite(STDERR, "Trecho encontrado {$n} vezes: " . substr(trim($a), 0, 70) . "\n"); exit(2); }
    $s = str_replace($a, $b, $s);
};

// 1. Fontes brasileiras
$troca("    return [\n        // Brasil (PT-BR)\n", <<<'P'
    $gnBr = static fn(string $q): string => 'https://news.google.com/rss/search?q=' . rawurlencode($q . ' when:2d') . '&hl=pt-BR&gl=BR&ceid=BR:pt-419';

    return [
        // Brasil: destas fontes só entram notícias sobre o país (ver radar_is_brazil) ou de gestão
        ['id' => 'mobiletime', 'name' => 'Mobile Time', 'url' => 'https://www.mobiletime.com.br/feed/', 'lang' => 'pt', 'default_category' => 'Technology', 'weight' => 13, 'region' => 'BR'],
        ['id' => 'convergencia', 'name' => 'Convergência Digital', 'url' => 'https://www.convergenciadigital.com.br/feed/', 'lang' => 'pt', 'default_category' => 'Technology', 'weight' => 13, 'region' => 'BR'],
        ['id' => 'teletime', 'name' => 'Teletime', 'url' => 'https://teletime.com.br/feed/', 'lang' => 'pt', 'default_category' => 'Technology', 'weight' => 12, 'region' => 'BR'],
        ['id' => 'finsiders', 'name' => 'Finsiders Brasil', 'url' => 'https://finsidersbrasil.com.br/feed/', 'lang' => 'pt', 'default_category' => 'Financial', 'weight' => 13, 'region' => 'BR'],
        ['id' => 'itforum', 'name' => 'IT Forum', 'url' => 'https://itforum.com.br/feed/', 'lang' => 'pt', 'default_category' => 'Technology', 'weight' => 12, 'region' => 'BR'],
        ['id' => 'gnbr-regulacao', 'name' => 'Google Notícias', 'url' => $gnBr('(LGPD OR ANPD OR "marco legal da IA" OR "PL 2338")'), 'lang' => 'pt', 'default_category' => 'Technology', 'weight' => 11, 'region' => 'BR'],
        ['id' => 'gnbr-seguranca', 'name' => 'Google Notícias', 'url' => $gnBr('("vazamento de dados" OR ransomware OR "ataque hacker" OR "ataque cibernético" OR "chaves Pix") Brasil'), 'lang' => 'pt', 'default_category' => 'Cyber', 'weight' => 11, 'region' => 'BR'],

        // Brasil (PT-BR)

P);

// 2. Google Notícias em português: separa o veículo do título e aceita só veículos conhecidos
$troca("            \$rawSummary = mb_strlen(\$content, 'UTF-8') >", <<<'P'
            if (($feed['region'] ?? '') === 'BR' && isset($item->source)) {
                $veiculo = trim((string)$item->source);
                if (!preg_match(RADAR_BR_OUTLETS, $veiculo)) {
                    continue;
                }
                if (str_ends_with($title, ' - ' . $veiculo)) {
                    $title = trim(substr($title, 0, -strlen(' - ' . $veiculo)));
                }
                $desc = $title;
                $feed['name'] = $veiculo;
            }
            $rawSummary = mb_strlen($content, 'UTF-8') >
P);

// 3. Categorias e reconhecimento do tema Brasil
$troca("function radar_detect_category(array \$item): string\n{\n", <<<'P'
const RADAR_BR_OUTLETS = '/^(estad[aã]o|folha|o globo|g1|valor|exame|cnn brasil|infomoney|jota|telesíntese|capital digital|agência brasil|(www\.)?gov\.br|uol|veja|poder360|tecmundo|olhar digital|bloomberg línea|correio braziliense|agência senado|agência câmara|gzh)/iu';

const RADAR_FINANCIAL = '/\b(fintechs?|bancos?|banks?|banking|pix|drex|stablecoins?|criptomoedas?|cryptocurrenc\w+|crypto (hacks?|exchanges?|wallets?|ventures?|firms?|markets?|tokens?)|bitcoin|pagamentos?|payments?|nubank|federal reserve|selic|open finance|tokeniza\w+|bolsa de valores|crédito)\b/u';
const RADAR_CONSULTING = '/\b(gartner|forrester|mckinsey|deloitte|accenture|kpmg|pwc|bcg|idc|cisos?|cios?|cfos?|governança|governance|líderes (de|brasileiros))\b/u';
const RADAR_GOODNEWS = '/\b(cancer|câncer|vaccines?|vacinas?|blind|deaf|paralyzed|disabilit\w+|accessibility|acessibilidade|alzheimer|rare diseases?|doenças raras|saves? lives|salva vidas|early detection|detecção precoce|clean energy|energia limpa|reforest\w+|desmatamento)\b/u';

/**
 * A notícia é sobre o Brasil? Olha o título e o começo do texto, não o nome do veículo.
 */
function radar_is_brazil(array $item): bool
{
    if (($item['feed']['lang'] ?? '') !== 'pt') {
        return false;
    }
    $text = mb_strtolower($item['title'] . ' ' . mb_substr((string)($item['paragraphs'][0] ?? ''), 0, 300, 'UTF-8'), 'UTF-8');
    return (bool)preg_match('/\b(brasil|brasileir[oa]s?|lgpd|anpd|pix|drex|banco central d[oe] brasil|bc alerta|stf|stj|tcu|cade|anatel|agu|cvm|câmara dos deputados|senado federal|marco legal|pl de ia|pl 2338|serpro|dataprev|gov\.br|nubank|bradesco|itaú|petrobras|são paulo|rio de janeiro|brasília|r\$ ?\d+)(?!\w)/u', $text);
}

/**
 * Palavras do título sem acento, para achar a mesma história em outra coleta.
 *
 * @return list<string>
 */
function radar_story_words(string $text): array
{
    $stop = ['para', 'com', 'por', 'uma', 'que', 'dos', 'das', 'nos', 'nas', 'sobre', 'como', 'mais', 'mil', 'rdc', 'dados', 'brasil', 'apos', 'diz', 'sao', 'tem', 'pelo', 'pela'];
    $text = strtr(mb_strtolower($text, 'UTF-8'), ['á' => 'a', 'à' => 'a', 'â' => 'a', 'ã' => 'a', 'é' => 'e', 'ê' => 'e', 'í' => 'i', 'ó' => 'o', 'ô' => 'o', 'õ' => 'o', 'ú' => 'u', 'ü' => 'u', 'ç' => 'c']);
    $words = array_filter(preg_split('/[^a-z0-9]+/', $text) ?: [], static fn(string $w): bool => strlen($w) >= 3 && !in_array($w, $stop, true));
    return array_values(array_unique($words));
}

/**
 * A mesma história brasileira já saiu nos últimos 4 dias, vinda de outro portal?
 */
function radar_br_already_published(array $item, string $postsDir): bool
{
    static $published = null;
    if ($published === null) {
        $published = [];
        $limit = date('Y-m-d', time() - 4 * 86400);
        foreach (glob($postsDir . '/20*.md') ?: [] as $file) {
            if (substr(basename($file), 0, 10) >= $limit
                && preg_match('/^title:\s*"(.+)"\s*$/m', (string)@file_get_contents($file, false, null, 0, 1500), $m)) {
                $published[] = radar_story_words($m[1]);
            }
        }
    }
    $words = radar_story_words((string)$item['title']);
    foreach ($published as $other) {
        if (count(array_intersect($words, $other)) >= 3) {
            return true;
        }
    }
    return false;
}

function radar_detect_category(array $item): string
{
    $title = mb_strtolower((string)$item['title'], 'UTF-8');
    if (($item['feed']['lang'] ?? '') === 'pt') {
        $item['paragraphs'] = array_slice($item['paragraphs'], 0, 1); // há fontes que mandam o texto inteiro
        $item['categories'] = [];
    }

P);
$troca("        \$cat = 'Cyber';\n    } elseif (preg_match('/\\b(billion|", <<<'P'
        $cat = 'Cyber';
    } elseif (preg_match('/\b(vazamentos?|vaza|incidentes? de segurança|ataques? (hacker|cibernéticos?)|cibersegurança)\b/u', $title)) {
        $cat = 'Cyber';
    } elseif (preg_match(RADAR_FINANCIAL, $title)) {
        $cat = 'Financial';
    } elseif (preg_match(RADAR_CONSULTING, $title)) {
        $cat = 'Consulting';
    } elseif (preg_match(RADAR_GOODNEWS, $title) && !preg_match('/\b(lawsuit|sues?|deaths?|dies|mort\w+|processo|fraud\w*)\b/u', $title)) {
        $cat = 'GoodNews';
    } elseif (preg_match('/\b(bilhão|bilhões|aquisição|fusão|demissões)\b/u', $title) || preg_match('/\b(billion|
P);
// sem quebra de linha extra depois de "(billion|"
$s = str_replace("preg_match('/\\b(billion|\nacquisition", "preg_match('/\\b(billion|acquisition", $s);
$s = str_replace("mb_strlen(\$content, 'UTF-8') >\n mb_strlen", "mb_strlen(\$content, 'UTF-8') > mb_strlen", $s);

// 4. Ruído: entretenimento e promoção bloqueiam pelo título, não por uma palavra solta no texto
$troca('|promoção|promocao|oferta|ofertas|black friday|deal|deals|horóscopo', '|promoção|promocao|oferta|ofertas|black friday|deals|gaming|gamer|videogames?|discounts?|\d+% off|\$\d+ off|percent off|save \$\d+|barato do dia|para comprar|horóscopo');
$troca('|filme|filmes|série|séries|netflix', '|filme|filmes|séries?(?! [a-f]\b)|netflix');
$troca('        if (preg_match($np, $title) || preg_match($np, $text)) {', '        if (preg_match($np, $title)) {');

// 5. Regras das notícias em português
$troca("    // 2. Blogs corporativos precisam provar", <<<'P'
    if (preg_match('/\b(most popular stories|year in review|favou?rites?|gifts?|christmas|best tech of|predictions for 20\d\d|sharp tech on video|review:|motherboard review|shop deals)(?!\w)/u', $title)) {
        return -100;
    }
    $isPt = ($item['feed']['lang'] ?? 'en') === 'pt';
    if ($isPt && preg_match('/\b(concurso|edital|vagas|salários?|recesso|loteria|mega-sena|golpe do|não caia|preso|presa|detid[oa]|retrospectiva|opinião|carros?|acostamento|barat[oa]s?|sem juros|cai de preço|melhor preço|presentes?|lembrancinhas?|jogadores)\b/u', $title)) {
        return -100;
    }
    if (($item['feed']['region'] ?? '') === 'BR' && !radar_is_brazil($item) && radar_detect_category($item) !== 'Consulting') {
        return 0; // assunto global: as fontes internacionais já cobrem
    }

    // 2. Blogs corporativos precisam provar
P);
$troca("    \$impactHits = 0;\n", <<<'P'
    // Gestão e impacto positivo
    $impactSignals[RADAR_CONSULTING] = 30;
    $impactSignals[RADAR_GOODNEWS] = 30;
    if ($isPt) {
        $impactSignals += [
            '/\b(vazamentos? de (dados|\d)|vazamentos?|vaza|ataques? (hacker|cibernéticos?)|falhas? críticas?|incidentes? (de segurança|cibernéticos?)|expõem? dados|dados expostos|exposição de dados|invasão|invadid[oa]s?)\b/u' => 38,
            '/\b(marco legal|pl de ia|pl 2338|anpd|lgpd|cade|stf|tcu|anatel|agu|cvm|multas?|multad[oa]s?|bilhão|bilhões|aquisição|adquire|fusão|demissões|banco central|regulamenta\w*|regulação|agenda regulatória|apagão|fora do ar)\b/u' => 34,
            '/\b(lança|lançam|supercomputador|código aberto|soberania digital|soberania|drex|tokenização|bate (novo )?recorde|recorde histórico|inédit[oa])\b/u' => 30,
        ];
    }

    $impactHits = 0;

P);

// 6. Vagas reservadas para o Brasil: 1 a cada 5 (2 de 10)
$troca("foreach (\$candidates as \$cand) {\n    if (\$published >= \$maxPerRun) {\n        break;\n    }\n", <<<'P'
// Vagas do Brasil: 1 a cada 5. Se faltar notícia boa do país, a vaga volta para as demais.
$candidates = array_values(array_filter($candidates, static fn(array $c): bool => !radar_is_brazil($c) || !radar_br_already_published($c, $POSTS_DIR)));
$brQuota = max(1, intdiv($maxPerRun, 5));
$brTaken = 0;
$brList = array_values(array_filter($candidates, 'radar_is_brazil'));
// O Google Notícias só traz o título: prefere o site que publicou a matéria
$brRank = static fn(array $c): int => $c['score'] - (str_starts_with((string)$c['feed']['id'], 'gnbr-') ? 40 : 0);
usort($brList, static fn(array $a, array $b): int => $brRank($b) <=> $brRank($a));
$queue = array_merge(array_map(static fn(array $c): array => $c + ['br_slot' => true], $brList), $candidates);

foreach ($queue as $cand) {
    if ($published >= $maxPerRun) {
        break;
    }
    if (isset($cand['br_slot']) && $brTaken >= $brQuota) {
        continue;
    }

P);
$troca("        \$usedSources[\$cand['feed']['id']] = true;\n        \$selectedTitleKw[] = \$candKw;\n        continue;\n", "        \$brTaken += isset(\$cand['br_slot']) ? 1 : 0;\n        \$usedSources[\$cand['feed']['id']] = true;\n        \$selectedTitleKw[] = \$candKw;\n        continue;\n");
$troca("    \$published++;\n    \$usedSources[\$cand['feed']['id']] = true;\n    \$selectedTitleKw[] = \$candKw;\n\n", "    \$published++;\n    \$brTaken += isset(\$cand['br_slot']) ? 1 : 0;\n    \$usedSources[\$cand['feed']['id']] = true;\n    \$selectedTitleKw[] = \$candKw;\n\n");
$troca("    \$rawFact = radar_excerpt(\$item['paragraphs'][0] ?? '', 520);", "    \$rawFact = radar_excerpt(preg_replace('/^resumo( ia)?:?\\s+/iu', '', \$item['paragraphs'][0] ?? '') ?? '', 520);");
$troca('radar_fetch_feeds_parallel($allFeeds, 16, 8)', 'radar_fetch_feeds_parallel($allFeeds, 18, 8)');
file_put_contents($out, $s);
echo "Correção aplicada.\n";
FIM_DA_CORRECAO
if grep -q radar_is_brazil "$CRON"; then echo "PRONTO: a correção já estava instalada."; exit 0; fi
php "$FIX" "$CRON" "$NOVO" || parar "o coletor mudou desde a cópia usada na correção."
php -l "$NOVO" >/dev/null || parar "a versão corrigida tem erro."
echo "Simulando uma coleta, sem publicar (até 1 minuto)..."
timeout 110 php "$NOVO" --dry-run --max=10 > "$SAIDA" 2>&1 || { tail -5 "$SAIDA"; parar "a simulação falhou."; }
grep -E 'Coleta paralela|Publicaria' "$SAIDA" | sed -E 's/^\[[^]]*\] //; s/ \| thumb=.*//'
grep -qE 'PHP (Fatal|Parse|Warning)|Fatal error|Warning:' "$SAIDA" && { grep -E 'Fatal|Parse|Warning' "$SAIDA" | head -3; parar "a simulação mostrou erro."; }
grep -q 'Coleta paralela finalizada: [4-9][0-9] fontes OK' "$SAIDA" || parar "poucas fontes responderam na simulação."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK/scripts" && cp -p "$CRON" "$BK/scripts/" || parar "o backup falhou."
chmod --reference="$CRON" "$NOVO" 2>/dev/null || chmod 644 "$NOVO"
mv -f "$NOVO" "$CRON" || parar "não consegui trocar o arquivo."
echo "Backup: $BK"
echo "PRONTO: o coletor agora captura notícias do Brasil."
