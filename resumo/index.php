<?php
// Resumo da Semana: uma edição por semana, escrita a partir das notícias do Radar.
//   /resumo/              edição mais recente
//   /resumo/2026-12-26    edição que terminou nessa data
//   /resumo/sitemap.xml   endereços para os buscadores
// Todo o conteúdo vem de edicoes.json. Ver LEIA-ME.md.
date_default_timezone_set('America/Sao_Paulo');
const SITE = 'https://radar.cadubarbosa.com.br';
const BASE = '/resumo/';
const REMOTO = 'https://raw.githubusercontent.com/cadubarbosabr/radar-content/main/resumo/edicoes.json';
const MESES = [1 => 'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];
const SEMANA = ['dom', 'seg', 'ter', 'qua', 'qui', 'sex', 'sáb'];

function e($s) { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }
function textos($a, $campos) {
    if (!is_array($a)) return false;
    foreach ($campos as $k) if (!is_string($a[$k] ?? null) || trim($a[$k]) === '') return false;
    return true;
}
function data_ok($d) { return is_string($d) && preg_match('/^(\d{4})-(\d\d)-(\d\d)$/D', $d, $m) && checkdate((int)$m[2], (int)$m[3], (int)$m[1]); }
function le($txt) {
    $c = json_decode((string)$txt, true);
    if (!is_array($c) || !preg_match('/^\d{4}-\d\d-\d\dT\d\d:\d\d$/D', $c['versao'] ?? '') || empty($c['edicoes']) || !is_array($c['edicoes'])) return null;
    foreach ($c['edicoes'] as $x) {
        if (!textos($x, ['inicio', 'fim', 'titulo', 'resumo']) || !data_ok($x['inicio']) || !data_ok($x['fim']) || !is_int($x['total'] ?? null)) return null;
        foreach (['dias' => ['data', 'texto'], 'historias' => ['tema', 'titulo', 'muda', 'falta'], 'agenda' => ['quando', 'texto'], 'mais' => ['titulo', 'tema', 'url']] as $k => $campos) {
            if (!is_array($x[$k] ?? null) || ($k !== 'mais' && !$x[$k])) return null;
            foreach ($x[$k] as $i) if (!textos($i, $campos)) return null;
        }
        foreach ($x['dias'] as $d) if (!data_ok($d['data'])) return null;
        foreach ($x['mais'] as $m) if (strpos($m['url'], SITE . '/noticia/') !== 0) return null;
        foreach ($x['historias'] as $h) {
            if (empty($h['texto']) || !is_array($h['texto']) || empty($h['fontes']) || !is_array($h['fontes'])) return null;
            foreach ($h['texto'] as $p) if (!is_string($p)) return null;
            foreach ($h['fontes'] as $f) if (!textos($f, ['nome', 'url']) || strpos($f['url'], 'https://') !== 0) return null;
        }
    }
    return $c;
}
// Usa o arquivo instalado ou o do GitHub, o que for mais novo. Consulta o GitHub no máximo uma vez por hora.
function dados() {
    $local = le(@file_get_contents(__DIR__ . '/edicoes.json'));
    $cache = __DIR__ . '/edicoes-remoto.json';
    if ((!is_file($cache) || filemtime($cache) < time() - 3600) && @touch($cache)) {
        $txt = @file_get_contents(REMOTO, false, stream_context_create(['http' => ['timeout' => 3, 'follow_location' => 0]]), 0, 3000000);
        if ($txt && le($txt)) @file_put_contents($cache, $txt, LOCK_EX);
    }
    $remoto = le(@file_get_contents($cache));
    return $remoto && (!$local || $remoto['versao'] > $local['versao']) ? $remoto : $local;
}
function periodo($x) {
    [$a, $b] = [$x['inicio'], $x['fim']];
    $p = function ($d, $ano) { return (int)substr($d, 8) . ' de ' . MESES[(int)substr($d, 5, 2)] . ($ano ? ' de ' . substr($d, 0, 4) : ''); };
    if (substr($a, 0, 7) === substr($b, 0, 7)) return (int)substr($a, 8) . ' a ' . $p($b, true);
    return $p($a, substr($a, 0, 4) !== substr($b, 0, 4)) . ' a ' . $p($b, true);
}

$c = dados();
if (!$c) { http_response_code(503); exit('Resumo indisponível.'); }
$ed = array_column($c['edicoes'], null, 'fim');
krsort($ed);
$v = is_string($_GET['v'] ?? null) ? $_GET['v'] : '';
if ($v === 'sitemap') {
    header('Content-Type: application/xml; charset=utf-8');
    echo '<?xml version="1.0" encoding="UTF-8"?>', "\n", '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">', "\n";
    foreach (array_keys($ed) as $d) echo '<url><loc>', SITE, BASE, $d, '</loc><lastmod>', $d, "</lastmod></url>\n";
    exit('</urlset>');
}
$x = $v === '' ? reset($ed) : ($ed[$v] ?? null);
header('Content-Type: text/html; charset=utf-8');
if ($x) header('Cache-Control: public, max-age=300'); else http_response_code(404);
$titulo = $x ? $x['titulo'] : 'Edição não encontrada';
$url = SITE . BASE . ($x ? $x['fim'] : '');
$palavras = 0;
if ($x) {
    $t = $x['resumo'];
    foreach ($x['dias'] as $d) $t .= ' ' . $d['texto'];
    foreach ($x['historias'] as $h) $t .= ' ' . $h['titulo'] . ' ' . implode(' ', $h['texto']) . ' ' . $h['muda'] . ' ' . $h['falta'];
    foreach ($x['agenda'] as $a) $t .= ' ' . $a['texto'];
    $palavras = count(preg_split('/\s+/u', $t));
}
$outras = array_filter($ed, function ($o) use ($x) { return !$x || $o['fim'] !== $x['fim']; });
?><!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><?= e($titulo) ?> | Resumo da Semana | Radar</title>
<?php if ($x): ?><meta name="description" content="<?= e($x['resumo']) ?>">
<meta name="robots" content="index, follow, max-snippet:-1">
<link rel="canonical" href="<?= e($url) ?>">
<meta property="og:site_name" content="RADAR | Cadu Barbosa"><meta property="og:locale" content="pt_BR"><meta property="og:type" content="article">
<meta property="og:title" content="<?= e($titulo) ?>"><meta property="og:description" content="<?= e($x['resumo']) ?>"><meta property="og:url" content="<?= e($url) ?>">
<script type="application/ld+json"><?= json_encode(['@context' => 'https://schema.org', '@type' => 'Article', 'headline' => $titulo, 'description' => $x['resumo'], 'url' => $url, 'mainEntityOfPage' => $url, 'inLanguage' => 'pt-BR', 'datePublished' => $x['fim'], 'author' => ['@type' => 'Organization', 'name' => 'RADAR | Cadu Barbosa', 'url' => SITE . '/'], 'publisher' => ['@type' => 'Organization', 'name' => 'RADAR | Cadu Barbosa', 'url' => SITE . '/']], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_HEX_TAG) ?></script>
<?php else: ?><meta name="robots" content="noindex">
<?php endif ?>
<link rel="icon" type="image/png" href="https://www.cadubarbosa.com.br/favicon.png">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;500;700;900&display=swap">
<link rel="stylesheet" href="<?= BASE ?>estilo.css?v=1">
</head><body>
<header><div class="w"><a class="logo" href="/"><i></i><span>RADAR<small>Cadu Barbosa</small></span></a><nav aria-label="Áreas do Radar"><a href="/">Notícias</a><a href="/produtos-ia/">Produtos de IA</a></nav></div></header>
<main>
<div class="w topo"><p class="data">Resumo da Semana<?= $x ? ', ' . periodo($x) : '' ?></p>
<h1><?= e($titulo) ?></h1>
<?php if (!$x): ?><p class="lead">Este endereço não existe. <a href="<?= BASE ?>">Leia a edição mais recente</a>.</p></div>
<?php else: ?>
<p class="lead"><?= e($x['resumo']) ?></p>
<p class="nota"><?= count($x['historias']) ?> histórias escolhidas entre <?= $x['total'] ?> notícias publicadas no Radar. Leitura de <?= max(1, (int)round($palavras / 200)) ?> minutos.</p></div>
<section class="faixa"><div class="w"><h2>A semana, dia a dia</h2><ol class="dias" style="--n:<?= count($x['dias']) ?>">
<?php foreach ($x['dias'] as $d): ?><li><time datetime="<?= $d['data'] ?>"><b><?= (int)substr($d['data'], 8) ?></b> <?= SEMANA[(int)date('w', strtotime($d['data']))] ?></time><p><?= e($d['texto']) ?></p></li>
<?php endforeach ?></ol></div></section>
<div class="w">
<?php foreach ($x['historias'] as $h): ?><article class="hist"><div class="t"><p class="tema"><?= e($h['tema']) ?></p><h2><?= e($h['titulo']) ?></h2><?php foreach ($h['texto'] as $p): ?><p><?= e($p) ?></p><?php endforeach ?></div>
<div class="lado"><div class="muda"><h3>O que muda na prática</h3><p><?= e($h['muda']) ?></p></div><div><h3>O que falta saber</h3><p><?= e($h['falta']) ?></p></div></div>
<p class="fontes">Fontes: <?php foreach ($h['fontes'] as $f): $dentro = strpos($f['url'], SITE . '/') === 0; ?><a href="<?= e($f['url']) ?>"<?= $dentro ? '' : ' target="_blank" rel="noopener"' ?>><?= e($f['nome']) ?></a><?php endforeach ?></p></article>
<?php endforeach ?></div>
<section class="agenda"><div class="w"><h2>O que acompanhar agora</h2><ul>
<?php foreach ($x['agenda'] as $a): ?><li><b><?= e($a['quando']) ?></b><span><?= e($a['texto']) ?></span></li>
<?php endforeach ?></ul></div></section>
<?php if ($x['mais']): ?><section class="w mais"><h2>Também foi notícia</h2><ul>
<?php foreach ($x['mais'] as $m): ?><li><a href="<?= e($m['url']) ?>"><?= e($m['titulo']) ?><small><?= e($m['tema']) ?></small></a></li>
<?php endforeach ?></ul></section><?php endif ?>
<section class="w partilha"><h2>Compartilhar esta edição</h2><p><a target="_blank" rel="noopener" href="https://www.linkedin.com/sharing/share-offsite/?url=<?= rawurlencode($url) ?>">LinkedIn</a><a target="_blank" rel="noopener" href="https://wa.me/?text=<?= rawurlencode($titulo . ' ' . $url) ?>">WhatsApp</a></p></section>
<?php endif ?>
<?php if ($outras): ?><section class="w mais"><h2>Outras edições</h2><ul>
<?php foreach ($outras as $o): ?><li><a href="<?= BASE . $o['fim'] ?>"><?= e($o['titulo']) ?><small><?= periodo($o) ?></small></a></li>
<?php endforeach ?></ul></section><?php endif ?>
</main>
<footer><div class="w"><p>Textos escritos com apoio de IA a partir das fontes citadas em cada história.</p><p><a href="/">Radar Cadu Barbosa</a> · <a href="/about">Sobre</a> · <a href="/contact">Contato</a> · <a href="/privacy">Privacidade</a></p></div></footer>
</body></html>
