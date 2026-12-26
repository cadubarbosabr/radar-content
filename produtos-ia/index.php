<?php
// Área "Produtos de IA": histórico das mudanças oficiais, separado por fornecedor.
//   /produtos-ia/            prazos próximos e as últimas mudanças de cada fornecedor
//   /produtos-ia/openai      histórico completo de um fornecedor
//   /produtos-ia/tudo        todos em ordem de data; aceita ?q=busca
// Todo o conteúdo vem de catalogo.json. Ver LEIA-ME.md.
date_default_timezone_set('America/Sao_Paulo');
const SITE = 'https://radar.cadubarbosa.com.br';
const BASE = '/produtos-ia/';
const REMOTO = 'https://raw.githubusercontent.com/cadubarbosabr/radar-content/main/produtos-ia/catalogo.json';
const POST_X = '~^https://x\.com/\w{1,15}/status/\d{5,25}$~D';
const TIPOS = ['modelo' => 'Modelo novo', 'recurso' => 'Recurso', 'acesso' => 'Acesso e preço', 'fim' => 'Encerramento'];
const MESES = [1 => 'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho', 'agosto', 'setembro', 'outubro', 'novembro', 'dezembro'];

function e($s) { return htmlspecialchars((string)$s, ENT_QUOTES, 'UTF-8'); }
function le($txt) {
    $c = json_decode((string)$txt, true);
    if (!is_array($c) || !preg_match('/^\d{4}-\d\d-\d\d$/', $c['atualizado'] ?? '') || empty($c['fornecedores']) || empty($c['mudancas'])) return null;
    $ids = array_column($c['fornecedores'], 'id');
    foreach ($c['mudancas'] as $m) {
        if (!in_array($m['fornecedor'] ?? '', $ids, true) || !isset(TIPOS[$m['tipo'] ?? '']) || !preg_match('/^\d{4}-\d\d(-\d\d)?$/', $m['data'] ?? '')
            || empty($m['titulo']) || empty($m['texto']) || empty($m['produto']) || strpos($m['fonte'] ?? '', 'https://') !== 0
            || (isset($m['post']) && !preg_match(POST_X, $m['post']))) return null;
    }
    foreach ($c['fornecedores'] as $f) foreach ($f['posts'] ?? [] as $u) if (!is_string($u) || !preg_match(POST_X, $u)) return null;
    foreach ($c['fornecedores'] as $f) foreach ($f['x'] ?? [] as $x) if (!preg_match('/^\w{1,15}$/', $x['conta'] ?? '') || empty($x['nome'])) return null;
    return $c;
}
// Usa o catálogo instalado ou o do GitHub, o que for mais novo. Consulta o GitHub no máximo uma vez por hora.
function catalogo() {
    $local = le(@file_get_contents(__DIR__ . '/catalogo.json'));
    $cache = __DIR__ . '/catalogo-remoto.json';
    if ((!is_file($cache) || filemtime($cache) < time() - 3600) && @touch($cache)) {
        $txt = @file_get_contents(REMOTO, false, stream_context_create(['http' => ['timeout' => 3, 'follow_location' => 0]]), 0, 2000000);
        if ($txt && le($txt)) @file_put_contents($cache, $txt, LOCK_EX);
    }
    $remoto = le(@file_get_contents($cache));
    return $remoto && (!$local || $remoto['atualizado'] > $local['atualizado']) ? $remoto : $local;
}
function dia($d) {
    $m = substr(MESES[(int)substr($d, 5, 2)], 0, 3);
    return strlen($d) === 7 ? $m : (int)substr($d, 8, 2) . ' ' . $m;
}
function mes($d) { return ucfirst(MESES[(int)substr($d, 5, 2)]) . ' de ' . substr($d, 0, 4); }
function simples($s) {
    $s = strtr(mb_strtolower($s, 'UTF-8'), ['á'=>'a','à'=>'a','â'=>'a','ã'=>'a','é'=>'e','ê'=>'e','í'=>'i','ó'=>'o','ô'=>'o','õ'=>'o','ú'=>'u','ü'=>'u','ç'=>'c']);
    return $s;
}
function ancora($m) { return substr(md5($m['fornecedor'] . $m['data'] . $m['titulo']), 0, 8); }

$c = catalogo();
if (!$c) { http_response_code(503); exit('Catálogo indisponível.'); }
$forn = array_column($c['fornecedores'], null, 'id');
$todas = $c['mudancas'];
usort($todas, function ($a, $b) { return strcmp(str_pad($b['data'], 10, '-15'), str_pad($a['data'], 10, '-15')); });
$por = array_fill_keys(array_keys($forn), []);
foreach ($todas as $m) $por[$m['fornecedor']][] = $m;

$v = $_GET['v'] ?? '';
$v = is_string($v) ? $v : '';
if ($v === 'sitemap') {
    header('Content-Type: application/xml; charset=utf-8');
    echo '<?xml version="1.0" encoding="UTF-8"?>', "\n", '<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">', "\n";
    foreach (array_merge(['', 'tudo'], array_keys($forn)) as $u) echo '<url><loc>', SITE, BASE, $u, '</loc><lastmod>', $c['atualizado'], "</lastmod></url>\n";
    exit('</urlset>');
}
$existe = $v === '' || $v === 'tudo' || isset($forn[$v]);
$q = $v === 'tudo' && is_string($_GET['q'] ?? null) ? trim(mb_substr($_GET['q'], 0, 80, 'UTF-8')) : '';
$tipo = $v !== '' && is_string($_GET['tipo'] ?? null) && isset(TIPOS[$_GET['tipo']]) ? $_GET['tipo'] : '';
$lista = $v === 'tudo' ? $todas : ($por[$v] ?? []);
if ($q !== '') {
    $termos = preg_split('/\s+/', simples($q));
    $lista = array_filter($lista, function ($m) use ($termos, $forn) {
        $t = simples($forn[$m['fornecedor']]['nome'] . ' ' . $m['produto'] . ' ' . $m['titulo'] . ' ' . $m['texto'] . ' ' . ($m['acao'] ?? ''));
        foreach ($termos as $x) if (strpos($t, $x) === false) return false;
        return true;
    });
}
$tem = array_count_values(array_column($lista, 'tipo'));
if ($tipo) $lista = array_filter($lista, function ($m) use ($tipo) { return $m['tipo'] === $tipo; });
$hoje = date('Y-m-d');
$prazos = array_filter($v === '' ? $todas : ($por[$v] ?? []), function ($m) use ($hoje) { return ($m['prazo'] ?? '') >= $hoje; });
usort($prazos, function ($a, $b) { return strcmp($a['prazo'], $b['prazo']); });

if (!$existe) { http_response_code(404); $h1 = 'Página não encontrada'; $desc = ''; }
elseif ($v === '') { $h1 = 'O que mudou nos produtos de IA'; $desc = 'Lançamentos, recursos, preços e encerramentos de OpenAI, Anthropic, Google, Microsoft, Amazon e outros, sempre com o link do anúncio oficial.'; }
elseif ($v === 'tudo') { $h1 = $q !== '' ? 'Resultados para “' . $q . '”' : 'Todas as mudanças, por data'; $desc = 'Linha do tempo das mudanças oficiais nos produtos de IA dos principais fornecedores.'; }
else { $h1 = $forn[$v]['nome'] . ': o que mudou'; $desc = 'Histórico das mudanças oficiais em ' . $forn[$v]['produtos'] . '.'; }
$url = SITE . BASE . ($existe ? $v : '');
if ($existe) header('Cache-Control: public, max-age=300');
header('Content-Type: text/html; charset=utf-8');

function item($m, $comNome) { global $forn; ?>
<li id="m<?= ancora($m) ?>"><time datetime="<?= e($m['data']) ?>"><?= dia($m['data']) ?></time><div>
<p class="et"><b class="t-<?= e($m['tipo']) ?>"><?= TIPOS[$m['tipo']] ?></b><?php if ($comNome): ?><a href="<?= BASE . e($m['fornecedor']) ?>"><?= e($forn[$m['fornecedor']]['nome']) ?></a><?php endif ?><span><?= e($m['produto']) ?></span></p>
<h3><?= e($m['titulo']) ?></h3><p><?= e($m['texto']) ?></p>
<?php if (!empty($m['acao'])): ?><p class="acao"><b>O que fazer:</b> <?= e($m['acao']) ?></p><?php endif ?>
<a class="of" href="<?= e($m['fonte']) ?>" target="_blank" rel="noopener">Fonte oficial ↗<span class="sr"> de <?= e($m['titulo']) ?></span></a>
<?php if (!empty($m['post'])): ?><details class="post"><summary>Post no X</summary><div data-post="<?= e(basename($m['post'])) ?>"><a href="<?= e($m['post']) ?>" target="_blank" rel="noopener">Abrir no X ↗</a></div></details><?php endif ?></div></li>
<?php }
function endereco($v, $tipo, $q) { $p = array_filter(['q' => $q, 'tipo' => $tipo], 'strlen'); return BASE . $v . ($p ? '?' . http_build_query($p) : ''); }
?><!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><?= e($h1) ?> | Radar Cadu Barbosa</title>
<?php if ($existe): ?><meta name="description" content="<?= e($desc) ?>">
<meta name="robots" content="<?= $q !== '' || $tipo ? 'noindex, follow' : 'index, follow, max-snippet:-1' ?>">
<link rel="canonical" href="<?= e($url) ?>">
<meta property="og:site_name" content="RADAR | Cadu Barbosa"><meta property="og:locale" content="pt_BR"><meta property="og:type" content="website">
<meta property="og:title" content="<?= e($h1) ?>"><meta property="og:description" content="<?= e($desc) ?>"><meta property="og:url" content="<?= e($url) ?>">
<script type="application/ld+json"><?= json_encode(['@context' => 'https://schema.org', '@type' => 'CollectionPage', 'name' => $h1, 'description' => $desc, 'url' => $url, 'inLanguage' => 'pt-BR', 'dateModified' => $c['atualizado'], 'isPartOf' => ['@type' => 'WebSite', 'name' => 'RADAR | Cadu Barbosa', 'url' => SITE . '/']], JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES | JSON_HEX_TAG) ?></script>
<?php else: ?><meta name="robots" content="noindex">
<?php endif ?>
<link rel="icon" type="image/png" href="https://www.cadubarbosa.com.br/favicon.png">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Roboto:wght@400;500;700&display=swap">
<link rel="stylesheet" href="<?= BASE ?>estilo.css?v=2">
</head><body>
<header><div><a class="logo" href="/"><i></i><span>RADAR<small>Cadu Barbosa</small></span></a><a href="/">Notícias</a></div></header>
<div class="pag">
<nav aria-label="Fornecedores"><ul>
<li><a href="<?= BASE ?>"<?= $v === '' ? ' aria-current="page"' : '' ?>>Visão geral</a></li>
<li><a href="<?= BASE ?>tudo"<?= $v === 'tudo' ? ' aria-current="page"' : '' ?>>Por data <small><?= count($todas) ?></small></a></li>
<?php foreach ($forn as $id => $f): ?><li><a href="<?= BASE . e($id) ?>"<?= $v === $id ? ' aria-current="page"' : '' ?>><?= e($f['nome']) ?> <small><?= count($por[$id]) ?></small></a></li>
<?php endforeach ?></ul></nav>
<script>{const a=document.querySelector('nav [aria-current]'),n=a&&a.closest('nav');if(n)n.scrollLeft=a.offsetLeft-n.offsetLeft-40}</script>
<main>
<h1><?= e($h1) ?></h1>
<?php if (!$existe): ?><p class="lead">Este endereço não existe. <a href="<?= BASE ?>">Veja a visão geral</a>.</p>
<?php else: ?>
<p class="lead"><?= e($desc) ?></p>
<p class="nota">Atualizado em <?= date('d/m/Y', strtotime($c['atualizado'])) ?></p>
<?php if ($v === '' || $v === 'tudo'): ?><form action="<?= BASE ?>tudo" role="search"><input type="search" name="q" value="<?= e($q) ?>" placeholder="Buscar produto, modelo ou assunto" aria-label="Buscar nas mudanças" maxlength="80"><button>Buscar</button></form><?php endif ?>
<?php if ($prazos): ?><section class="prazos"><h2>Prazos que vêm aí</h2><ul>
<?php foreach ($prazos as $m): ?><li><time datetime="<?= e($m['prazo']) ?>"><?= date('d/m/Y', strtotime($m['prazo'])) ?></time><a href="<?= BASE . e($m['fornecedor']) ?>#m<?= ancora($m) ?>"><?php if ($v === ''): ?><b><?= e($forn[$m['fornecedor']]['nome']) ?></b> <?php endif ?><?= e(preg_replace('/ em \d{1,2}º? de \p{L}+ de \d{4}$/u', '', $m['titulo'])) ?></a></li>
<?php endforeach ?></ul></section><?php endif ?>
<?php if (isset($forn[$v]) && !empty($forn[$v]['x'])): ?>
<section class="noX"><h2><?= e($forn[$v]['nome']) ?> no X</h2>
<?php if (!empty($forn[$v]['posts'])): ?><div class="posts"><?php foreach (array_slice($forn[$v]['posts'], 0, 3) as $u): ?><div class="cx" data-post="<?= e(basename($u)) ?>"><a href="<?= e($u) ?>" target="_blank" rel="noopener">Post de @<?= e(explode('/', $u)[3]) ?> ↗</a></div><?php endforeach ?></div><?php endif ?>
<p class="contas">Contas oficiais: <?php foreach ($forn[$v]['x'] as $i => $x): ?><?= $i ? ' · ' : '' ?><a href="https://x.com/<?= e($x['conta']) ?>" target="_blank" rel="noopener" title="<?= e($x['nome']) ?>">@<?= e($x['conta']) ?></a><?php endforeach ?></p></section>
<?php endif ?>
<?php if ($v === ''): foreach ($forn as $id => $f): if (!$por[$id]) continue; ?>
<section class="forn"><h2><a href="<?= BASE . e($id) ?>"><?= e($f['nome']) ?></a><small><?= e($f['produtos']) ?></small></h2>
<ol><?php foreach (array_slice($por[$id], 0, 3) as $m) item($m, false) ?></ol>
<?php if (count($por[$id]) > 3): ?><a class="mais" href="<?= BASE . e($id) ?>">Ver as <?= count($por[$id]) ?> mudanças: <?= e($f['nome']) ?></a><?php endif ?></section>
<?php endforeach; else: ?>
<div class="filtro" role="group" aria-label="Filtrar por tipo"><a href="<?= e(endereco($v, '', $q)) ?>"<?= $tipo ? '' : ' aria-current="true"' ?>>Tudo</a><?php foreach (TIPOS as $k => $n): if (empty($tem[$k])) continue; ?><a href="<?= e(endereco($v, $k, $q)) ?>"<?= $tipo === $k ? ' aria-current="true"' : '' ?>><?= $n ?> <small><?= $tem[$k] ?></small></a><?php endforeach ?></div>
<?php if (!$lista): ?><p class="lead">Nada encontrado. <a href="<?= BASE ?>tudo">Ver todas as mudanças</a>.</p><?php endif ?>
<?php $grupo = ''; foreach ($lista as $m): if ($grupo !== mes($m['data'])): if ($grupo) echo '</ol></section>'; $grupo = mes($m['data']); ?><section class="mes"><h2><?= $grupo ?></h2><ol>
<?php endif; item($m, $v === 'tudo'); endforeach; if ($grupo) echo '</ol></section>'; ?>
<?php endif ?>
<?php endif ?>
</main></div>
<?php if ($existe): ?><script src="<?= BASE ?>x.js?v=1" defer></script><?php endif ?>
<footer><p>Entram aqui apenas mudanças relevantes publicadas pelo próprio fornecedor. Resumos em português feitos pelo Radar.</p><p><a href="/">Radar Cadu Barbosa</a> · <a href="/about">Sobre</a> · <a href="/contact">Contato</a> · <a href="/privacy">Privacidade</a></p></footer>
</body></html>
