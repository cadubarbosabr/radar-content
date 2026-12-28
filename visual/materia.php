<?php
// RADAR: página própria de cada notícia, com o texto no HTML e endereço legível.
//   /noticia/titulo-da-materia-1a2b3c4d   página da notícia
//   /?id=<md5>                            endereço antigo: redireciona (301) para o novo
//   /sitemap-posts-AAAA-MM.xml            sitemap do mês com os endereços novos
// Fica na raiz do site, ao lado do default.php. As regras estão em htaccess-seo.txt.

const SITE = 'https://radar.cadubarbosa.com.br';
const POSTS = __DIR__ . '/posts';
const CHAMADA = 'Na prática';
const GENERICOS = [ // frases padrão do coletor: iguais às do radar-visual.js
    'Sinais como este reforçam a urgência de monitoramento contínuo',
    'Movimentos estruturais na camada de infraestrutura e plataformas definem',
    'A evolução acelerada de modelos e agentes exige que lideranças avaliem',
    'Identidade é o novo perímetro: proteger credenciais',
];
date_default_timezone_set('America/Sao_Paulo');
mb_internal_encoding('UTF-8');

function e($s) { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }
function limpo($s) { return trim(preg_replace('/\s+/u', ' ', (string)$s)); }
function chave($s) { return preg_replace('/[^\p{L}\p{N}]+/u', '', mb_strtolower(limpo($s))); }
function comeca($s, $p) { return $p !== '' && strncmp($s, $p, strlen($p)) === 0; }

function slug($t) {
    $de = ['á','à','â','ã','ä','é','è','ê','ë','í','ì','î','ï','ó','ò','ô','õ','ö','ú','ù','û','ü','ç','ñ'];
    $pa = ['a','a','a','a','a','e','e','e','e','i','i','i','i','o','o','o','o','o','u','u','u','u','c','n'];
    $s = trim(preg_replace('/[^a-z0-9]+/', '-', str_replace($de, $pa, mb_strtolower($t))), '-');
    if (strlen($s) > 70) $s = preg_replace('/-[^-]*$/', '', substr($s, 0, 71));
    return $s !== '' ? $s : 'noticia';
}

// Tira a assinatura do agregador e encurta só em pontos que não mudam o sentido.
function titulo_limpo($t, $fato) {
    $t = limpo($t);
    if (preg_match('/^(.{20,}?)\s*\(([^()]+)\)$/u', $t, $m) && (strpos($m[2], '/') !== false || comeca(chave($fato), chave($m[2])))) $t = $m[1];
    elseif (preg_match('/^(.{20,}) - ([^-]{3,60})$/u', $t, $m) && chave($fato) === chave($t)) $t = $m[1];
    if (mb_strlen($t) > 90 && preg_match('/^(.{40,}?)(?:;\s|,\s(?=(?:d[oae]s?|dizendo|incluindo|aparentemente)\s))/u', $t, $m)) $t = $m[1];
    return $t;
}
function fato_limpo($f, $titulo) {
    $i = mb_strpos($f, ' — ');
    if ($i && mb_strlen($f) - $i > 60 && strpos(chave(mb_substr($f, 0, $i)), mb_substr(chave($titulo), 0, 25)) !== false) $f = limpo(mb_substr($f, $i + 3));
    return comeca(chave($f), chave($titulo)) && mb_strlen($f) < mb_strlen($titulo) + 60 ? '' : $f;
}

function quando($s) {
    $mes = ['jan'=>1,'fev'=>2,'feb'=>2,'mar'=>3,'abr'=>4,'apr'=>4,'mai'=>5,'may'=>5,'jun'=>6,'jul'=>7,'ago'=>8,'aug'=>8,'set'=>9,'sep'=>9,'out'=>10,'oct'=>10,'nov'=>11,'dez'=>12,'dec'=>12];
    if (preg_match('/(\d{1,2})\s+(?:de\s+)?(\p{L}{3})\p{L}*\.?\s+(?:de\s+)?(\d{4})(?:\D+(\d{1,2}):(\d{2}))?/u', mb_strtolower($s), $m) && isset($mes[$m[2]]))
        return mktime((int)($m[4] ?? 0), (int)($m[5] ?? 0), 0, $mes[$m[2]], (int)$m[1], (int)$m[3]);
    return strtotime($s) ?: 0;
}

function ler($arq) {
    $c = @file_get_contents($arq);
    if ($c === false || !preg_match('/^\x{FEFF}?---\s*\R(.*?)\R---\s*\R(.*)$/su', $c, $m)) return null;
    $meta = [];
    foreach (preg_split('/\R/', $m[1]) as $l) if (strpos($l, ':') !== false) {
        [$k, $v] = explode(':', $l, 2);
        $meta[trim($k)] = stripslashes(trim(trim($v), '"\''));
    }
    $id = md5(basename($arq));
    $p = ['id' => $id, 'corpo' => $m[2], 'categoria' => $meta['category'] ?? 'Briefing', 'imagem' => $meta['image'] ?? '',
          'autor' => $meta['author'] ?? 'Cadu Barbosa', 'resumo' => limpo($meta['excerpt'] ?? ''), 'ts' => quando($meta['date'] ?? ''),
          'fato' => '', 'contexto' => '', 'pratica' => '', 'fonte' => '', 'link' => '', 'nova' => false];
    if (!$p['ts']) $p['ts'] = filemtime($arq);
    $titulo = limpo($meta['title'] ?? 'Notícia');
    if (preg_match_all('/^### /m', $m[2]) === 1) {
        preg_match_all('/^[-*]\s+\*\*(.+?)\*\*:?\s*(.*)$/mu', $m[2], $li, PREG_SET_ORDER);
        foreach ($li as $x) {
            $n = mb_strtolower($x[1]); $txt = limpo(html_entity_decode(preg_replace(['/\[([^\]]*)\]\([^)]*\)/u', '/[*`]/'], ['$1', ''], $x[2]), ENT_QUOTES, 'UTF-8'));
            if (preg_match('/^(o )?fato/u', $n)) $p['fato'] = $txt;
            elseif (comeca($n, 'contexto')) $p['contexto'] = $txt;
            elseif (preg_match('/insight|na prática/u', $n)) $p['pratica'] = $txt;
            elseif (comeca($n, 'fonte') && preg_match('/\[([^\]]*)\]\((https?:\/\/[^\s)]+)/iu', $x[2], $l)) {
                $p['link'] = $l[2]; $p['fonte'] = limpo(preg_replace('/^Ler matéria completa em\s*/iu', '', $l[1]));
            }
        }
        $p['nova'] = $p['fato'] !== '';
    }
    $p['titulo'] = $titulo;
    if ($p['nova']) {
        foreach (GENERICOS as $g) if (comeca($p['pratica'], $g)) $p['pratica'] = '';
        $p['titulo'] = titulo_limpo($titulo, $p['fato']);
        if (comeca($p['link'], 'https://news.google.com/') && preg_match('/ - ([^-]{3,60})$/u', $titulo, $g)) $p['fonte'] = $g[1];
        $p['fato'] = fato_limpo($p['fato'], $titulo);
    }
    $p['url'] = SITE . '/noticia/' . slug($p['titulo']) . '-' . substr($id, 0, 8);
    return $p;
}
function arquivos() { $f = glob(POSTS . '/*.md') ?: []; rsort($f); return $f; }
function acha($ini) { foreach (arquivos() as $f) if (comeca(md5(basename($f)), $ini)) return $f; return null; }

/* ---------- Sitemap do mês ---------- */
if (isset($_GET['mes']) && preg_match('/^\d{4}-\d{2}$/', $_GET['mes'])) {
    $itens = [];
    foreach (arquivos() as $f) { $p = ler($f); if ($p && date('Y-m', $p['ts']) === $_GET['mes']) $itens[] = $p; }
    if (!$itens) { http_response_code(404); exit; }
    header('Content-Type: application/xml; charset=utf-8');
    header('Cache-Control: public, max-age=900');
    echo '<?xml version="1.0" encoding="UTF-8"?>', "\n", '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">', "\n";
    foreach ($itens as $p) echo '<url><loc>', e($p['url']), '</loc><lastmod>', date('c', $p['ts']), "</lastmod></url>\n";
    echo '</urlset>';
    exit;
}

/* ---------- Notícia ---------- */
$antigo = $_GET['id'] ?? '';
$novo = $_GET['n'] ?? '';
$ini = is_string($antigo) && preg_match('/^[a-f0-9]{32}$/', $antigo) ? $antigo : (is_string($novo) && preg_match('/^[a-f0-9]{8}$/', $novo) ? $novo : '');
$arq = $ini ? acha($ini) : null;
$p = $arq ? ler($arq) : null;

if ($p && ($antigo || (string)($_GET['s'] ?? '') !== slug($p['titulo']))) {
    header('Location: ' . $p['url'], true, 301);
    exit;
}
if (!$p) http_response_code(404); else header('Cache-Control: public, max-age=300');
header('Content-Type: text/html; charset=utf-8');

$rel = [];
if ($p) foreach (array_slice(arquivos(), 0, 80) as $f) {
    if ($f === $arq) continue;
    $r = ler($f);
    if ($r && $r['categoria'] === $p['categoria']) { $rel[] = $r; if (count($rel) === 4) break; }
}

$img = '';
if ($p && preg_match('/^[\w\-.\/]+$/', $p['imagem']) && strpos($p['imagem'], '..') === false && is_file(__DIR__ . '/' . $p['imagem'])) {
    $tam = @getimagesize(__DIR__ . '/' . $p['imagem']);
    // Fora: miniaturas e ilustrações genéricas (de meses antes da notícia).
    $mesma = !preg_match('/(\d{4})-(\d\d)-\d\d-/', $p['imagem'], $d) || abs(($d[1] - date('Y', $p['ts'])) * 12 + $d[2] - date('n', $p['ts'])) <= 1;
    if ($tam && $tam[0] >= 400 && $mesma) $img = '/' . $p['imagem'];
}
$desc = $p ? ($p['fato'] ?: ($p['resumo'] ?: $p['titulo'])) : '';
if (mb_strlen($desc) > 158) $desc = preg_replace('/\s+\S*$/u', '', mb_substr($desc, 0, 157)) . '…';
$sufixo = $p && mb_strlen($p['titulo']) <= 52 ? ' | Radar' : '';

if ($p) {
    $org = ['@type' => 'Organization', '@id' => SITE . '/#organization', 'name' => 'RADAR | Cadu Barbosa', 'url' => SITE . '/'];
    $art = ['@type' => 'NewsArticle', 'headline' => $p['titulo'], 'description' => $desc, 'datePublished' => date('c', $p['ts']), 'dateModified' => date('c', $p['ts']),
            'inLanguage' => 'pt-BR', 'articleSection' => $p['categoria'], 'mainEntityOfPage' => $p['url'], 'publisher' => $org,
            'author' => ['@type' => 'Person', 'name' => $p['autor'], 'url' => 'https://www.cadubarbosa.com.br/sobre']];
    if ($img) $art['image'] = [SITE . $img];
    if ($p['link']) $art['isBasedOn'] = $p['link'];
    $ld = ['@context' => 'https://schema.org', '@graph' => [$art, ['@type' => 'BreadcrumbList', 'itemListElement' => [
        ['@type' => 'ListItem', 'position' => 1, 'name' => 'Radar', 'item' => SITE . '/'],
        ['@type' => 'ListItem', 'position' => 2, 'name' => $p['categoria'], 'item' => SITE . '/?cat=' . rawurlencode($p['categoria'])],
        ['@type' => 'ListItem', 'position' => 3, 'name' => $p['titulo']]]]]];
}
?>
<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<?php if ($p): ?>
<title><?= e($p['titulo'] . $sufixo) ?></title>
<meta name="description" content="<?= e($desc) ?>">
<meta name="robots" content="index, follow, max-image-preview:large, max-snippet:-1">
<link rel="canonical" href="<?= e($p['url']) ?>">
<meta property="og:site_name" content="RADAR | Cadu Barbosa"><meta property="og:locale" content="pt_BR"><meta property="og:type" content="article">
<meta property="og:title" content="<?= e($p['titulo']) ?>"><meta property="og:description" content="<?= e($desc) ?>"><meta property="og:url" content="<?= e($p['url']) ?>">
<?php if ($img): ?><meta property="og:image" content="<?= e(SITE . $img) ?>">
<?php endif ?><meta property="article:published_time" content="<?= date('c', $p['ts']) ?>">
<meta name="twitter:card" content="<?= $img ? 'summary_large_image' : 'summary' ?>">
<script type="application/ld+json"><?= json_encode($ld, JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_HEX_TAG) ?></script>
<?php else: ?><title>Notícia não encontrada | Radar</title><meta name="robots" content="noindex">
<?php endif ?>
<link rel="alternate" type="application/rss+xml" title="RADAR | Cadu Barbosa" href="/rss.xml">
<link rel="icon" type="image/png" href="https://www.cadubarbosa.com.br/favicon.png">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;500;700&display=swap">
<link rel="stylesheet" href="/visual/materia.css?v=2">
</head><body>
<header><div><a class="logo" href="/"><i></i><span>RADAR<small>Cadu Barbosa</small></span></a><a href="/">Todas as notícias</a></div></header>
<main>
<?php if (!$p): ?>
<h1>Notícia não encontrada</h1><p class="lead">O endereço pode ter mudado. <a href="/">Veja as notícias mais recentes</a>.</p>
<?php else: ?>
<article>
<p class="meta"><a href="/?cat=<?= e(rawurlencode($p['categoria'])) ?>"><?= e($p['categoria']) ?></a><span><?= e($p['fonte'] ?: $p['autor']) ?></span><time datetime="<?= date('c', $p['ts']) ?>"><?= date(date('H:i', $p['ts']) === '00:00' ? 'd/m/Y' : 'd/m/Y \à\s H:i', $p['ts']) ?></time></p>
<h1><?= e($p['titulo']) ?></h1>
<?php $t = rawurlencode($p['titulo']); $u = rawurlencode($p['url']); ?>
<div class="redes"><span>Compartilhar</span>
<?php foreach ([
    ['em', 'Enviar por E-mail', "mailto:?subject=$t&body=$t%0A%0A$u"],
    ['wa', 'Compartilhar no WhatsApp', "https://wa.me/?text=$t%20$u"],
    ['li', 'Compartilhar no LinkedIn', "https://www.linkedin.com/sharing/share-offsite/?url=$u"],
    ['fb', 'Compartilhar no Facebook', "https://www.facebook.com/sharer/sharer.php?u=$u"],
    ['tw', 'Compartilhar no X', "https://twitter.com/intent/tweet?text=$t&url=$u"],
] as [$c, $nome, $href]): ?><a class="<?= $c ?>" href="<?= e($href) ?>" target="_blank" rel="noopener" aria-label="<?= $nome ?>" title="<?= $nome ?>"><svg aria-hidden="true"><use href="/visual/redes.svg?v=1#<?= $c ?>"/></svg></a>
<?php endforeach ?></div>
<?php if ($p['nova'] && $p['fato']): ?><p class="lead"><?= e($p['fato']) ?></p><?php endif ?>
<?php if ($img): ?><img src="<?= e($img) ?>" alt="" width="<?= (int)$tam[0] ?>" height="<?= (int)$tam[1] ?>"><?php endif ?>
<?php if ($p['nova']): ?>
<?php if ($p['pratica']): ?><section class="why"><h2><?= CHAMADA ?></h2><p><?= e($p['pratica']) ?></p></section><?php endif ?>
<?php if ($p['contexto']): ?><section><h2>Contexto</h2><p><?= e($p['contexto']) ?></p></section><?php endif ?>
<?php if ($p['link']): ?><a class="cta" href="<?= e($p['link']) ?>" target="_blank" rel="noopener"><span>Ler a matéria completa no <?= e($p['fonte']) ?></span><span>↗</span></a><?php endif ?>
<?php else:
    if (is_file(__DIR__ . '/Parsedown.php')) { require_once __DIR__ . '/Parsedown.php'; $md = new Parsedown(); $md->setSafeMode(true); $html = $md->text($p['corpo']); }
    else $html = '<p>' . nl2br(e($p['corpo'])) . '</p>';
    echo '<div class="edicao">', $html, '</div>';
endif ?>
</article>
<?php if ($rel): ?><nav aria-label="Notícias relacionadas"><h2>Mais em <?= e($p['categoria']) ?></h2><ul>
<?php foreach ($rel as $r): ?><li><a href="<?= e(substr($r['url'], strlen(SITE))) ?>"><?= e($r['titulo']) ?></a><small><?= date('d/m/Y', $r['ts']) ?></small></li>
<?php endforeach ?></ul></nav><?php endif ?>
<?php endif ?>
</main>
<footer><a href="/">Radar Cadu Barbosa</a> · <a href="/about">Sobre</a> · <a href="/contact">Contato</a> · <a href="/privacy">Privacidade</a> · <a href="/rss.xml">RSS</a></footer>
</body></html>
