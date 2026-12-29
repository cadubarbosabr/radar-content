<?php
// Testes do doodle. Uso: php doodle/testar.php
require __DIR__ . '/doodle.php';
$falhas = 0;
$n = 0;
function confere(string $nome, $veio, $esperado): void
{
    global $falhas, $n;
    $n++;
    $ok = $veio === $esperado;
    $falhas += $ok ? 0 : 1;
    echo $ok ? 'ok    ' : 'FALHA ', $nome, ' -> ', var_export($veio, true), $ok ? '' : ' (esperado ' . var_export($esperado, true) . ')', "\n";
}
$mostra = static function (string $dia): string {
    $h = radar_doodle_html($dia);
    return $h === '' ? 'banner normal' : (preg_match('/aria-label="([^"]+)"/', $h, $m) ? $m[1] : '?');
};
echo "Ano Novo, dia a dia\n";
foreach (['2026-12-28' => 'banner normal', '2026-12-29' => 'Feliz 2027', '2026-12-30' => 'Feliz 2027', '2026-12-31' => 'Feliz 2027',
    '2027-01-01' => 'Feliz 2027', '2027-01-02' => 'Feliz 2027', '2027-01-03' => 'banner normal', '2027-06-15' => 'banner normal',
    '2027-12-29' => 'Feliz 2028', '2028-01-02' => 'Feliz 2028'] as $dia => $esperado) {
    confere($dia, $mostra($dia), $esperado);
}
echo "\nDemais datas\n";
foreach (['2027-02-05' => 'banner normal', '2027-02-06' => 'Feliz Carnaval', '2027-02-09' => 'Feliz Carnaval', '2027-02-10' => 'Feliz Carnaval', '2027-02-11' => 'banner normal',
    '2027-03-07' => 'banner normal', '2027-03-08' => 'Dia Internacional da Mulher', '2027-03-09' => 'banner normal',
    '2027-03-25' => 'banner normal', '2027-03-26' => 'Feliz Páscoa', '2027-03-28' => 'Feliz Páscoa', '2027-03-29' => 'banner normal',
    '2028-02-29' => 'Feliz Carnaval', '2028-04-16' => 'Feliz Páscoa', '2038-03-08' => 'Dia Internacional da Mulher', '2038-03-09' => 'Feliz Carnaval'] as $dia => $esperado) {
    confere($dia, $mostra($dia), $esperado);
}
echo "\nCada item tem arte larga e de celular, sem repetir ids nem nomes de classe\n";
$vistos = [];
foreach (json_decode(file_get_contents(__DIR__ . '/datas.json'), true) as $item) {
    foreach (['', '-celular'] as $tipo) {
        $svg = (string)@file_get_contents(__DIR__ . "/arte/{$item['arte']}$tipo.svg");
        preg_match_all('/\bid="([^"]+)"/', $svg, $m);
        preg_match_all('/url\(#([^)]+)\)/', $svg, $u);
        $ok = @simplexml_load_string($svg) !== false && count($m[1]) === count(array_unique($m[1])) && !array_intersect($m[1], $vistos)
            && !array_diff($u[1], $m[1]) && !preg_match('/<(script|image|foreignObject)|\son\w+=|https?:(?!\/\/www\.w3\.org\/2000\/svg")/i', $svg);
        $vistos = array_merge($vistos, $m[1]);
        confere($item['arte'] . $tipo, $ok, true);
    }
}
echo "\nHoras-limite no fuso de São Paulo (relógio do servidor em UTC)\n";
foreach (['2026-12-29T02:59:59Z' => 'banner normal', '2026-12-29T03:00:00Z' => 'Feliz 2027', '2027-01-01T02:59:59Z' => 'Feliz 2027',
    '2027-01-01T03:00:00Z' => 'Feliz 2027', '2027-01-03T02:59:59Z' => 'Feliz 2027', '2027-01-03T03:00:00Z' => 'banner normal'] as $hora => $esperado) {
    foreach (['UTC', 'Asia/Tokyo'] as $fuso) {
        date_default_timezone_set($fuso);
        confere("$hora, servidor em $fuso", $mostra(radar_doodle_hoje(strtotime($hora))), $esperado);
    }
}
date_default_timezone_set('America/Sao_Paulo');
echo "\nDatas móveis, para os próximos doodles\n";
foreach ([['pascoa', 2027, '2027-03-28'], ['pascoa', 2028, '2028-04-16'], ['pascoa', 2038, '2038-04-25'], ['pascoa-47', 2027, '2027-02-09'],
    ['second sunday of may', 2027, '2027-05-09'], ['second sunday of august', 2027, '2027-08-08'], ['02-30', 2027, ''], ['texto errado', 2027, '']] as [$regra, $ano, $esperado]) {
    confere("$regra em $ano", radar_doodle_data($regra, $ano), $esperado);
}
echo "\nItem novo só com configuração e arte; erros deixam o banner normal\n";
$t = sys_get_temp_dir() . '/doodle-' . bin2hex(random_bytes(4));
mkdir("$t/arte", 0700, true);
$tem = static fn(string $dia): bool => radar_doodle_html($dia, $t) !== '';
file_put_contents("$t/arte/teste.svg", '<svg></svg>');
file_put_contents("$t/datas.json", '[{"nome":"Teste","de":"pascoa-1","ate":"pascoa","arte":"teste","texto":"T"},{"nome":"Sem arte","de":"07-01","ate":"07-02","arte":"nao-existe"},{"nome":"Incompleto"}]');
confere('data nova cadastrada', $tem('2027-03-27'), true);
confere('dia seguinte ao fim', $tem('2027-03-29'), false);
confere('arte que não existe', $tem('2027-07-01'), false);
file_put_contents("$t/datas.json", '[{"nome": ');
confere('configuração quebrada', $tem('2027-03-27'), false);
unlink("$t/datas.json");
confere('configuração ausente', $tem('2027-03-27'), false);
unlink("$t/arte/teste.svg");
rmdir("$t/arte");
rmdir($t);
echo "\n", $falhas ? "REPROVADO: $falhas de $n testes falharam.\n" : "APROVADO: $n testes.\n";
exit($falhas ? 1 : 0);
