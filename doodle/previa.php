<?php
// Prévia local: mostra o site no ar com o doodle desta pasta, na data que você escolher. Não altera o site.
// Na pasta do repositório: PHP_CLI_SERVER_WORKERS=8 php -S localhost:8000 doodle/previa.php
// No navegador: http://localhost:8000/?data=2026-12-31 (sem "data", vale o dia de hoje em São Paulo)
if (PHP_SAPI !== 'cli-server') {
    http_response_code(404);
    exit;
}
require __DIR__ . '/doodle.php';
$site = 'https://radar.cadubarbosa.com.br';
$pedido = $_GET;
$dia = (string)($pedido['data'] ?? radar_doodle_hoje(time()));
unset($pedido['data']);
$caminho = (string)parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
$corpo = @file_get_contents($site . $caminho . ($pedido ? '?' . http_build_query($pedido) : ''), false, stream_context_create(['http' => ['ignore_errors' => true, 'timeout' => 30]]));
if ($corpo === false) {
    http_response_code(502);
    exit('Não consegui abrir o site. Confira a internet e se o PHP tem a extensão openssl.');
}
foreach ($http_response_header as $h) {
    if (preg_match('/^(HTTP\/\S+ [45]\d\d|Content-Type:)/i', $h)) header($h);
    if (stripos($h, 'Content-Security-Policy:') === 0) header(str_replace('; upgrade-insecure-requests', '', $h));
}
if ($caminho === '/') {
    // Tira o doodle do próprio site, se houver, e põe o da data escolhida no mesmo lugar.
    $corpo = preg_replace('/<div id="doodle".*?<!--\/doodle-->/s', '', $corpo);
    $corpo = preg_replace_callback('/<header[^>]*>\s*/', fn($m) => $m[0] . radar_doodle_html($dia), $corpo, 1);
}
echo $corpo;
