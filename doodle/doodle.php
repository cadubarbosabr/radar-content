<?php
// Doodle do topo: escolhe a arte pela data de São Paulo. Fora das datas de datas.json, não imprime nada.
// Entra no default.php, dentro do <header>. Qualquer erro na configuração ou na arte deixa o banner normal.

/** Data de uma regra no ano dado: "12-29", "pascoa-47" (dias antes ou depois da Páscoa), "dia-256" (do ano) "second sunday of may" ou "second sunday of may -1 day". */
function radar_doodle_data(string $regra, int $ano): string
{
    if (preg_match('/^(\d\d)-(\d\d)$/', $regra, $m)) {
        return checkdate((int)$m[1], (int)$m[2], $ano) ? "$ano-$regra" : '';
    }
    if (preg_match('/^dia-(\d{1,3})$/', $regra, $m)) {
        return date('Y-m-d', mktime(12, 0, 0, 1, (int)$m[1], $ano));
    }
    if (preg_match('/^pascoa([+-]\d+)?$/', $regra, $m)) {
        // Algoritmo gregoriano da Páscoa (Meeus)
        $a = $ano % 19; $b = intdiv($ano, 100); $c = $ano % 100;
        $h = (19 * $a + $b - intdiv($b, 4) - intdiv($b - intdiv($b + 8, 25) + 1, 3) + 15) % 30;
        $l = (32 + 2 * ($b % 4) + 2 * intdiv($c, 4) - $h - $c % 4) % 7;
        $n = $h + $l - 7 * intdiv($a + 11 * $h + 22 * $l, 451) + 114;
        return date('Y-m-d', mktime(12, 0, 0, intdiv($n, 31), $n % 31 + 1 + (int)($m[1] ?? 0), $ano));
    }
    // O ano vem logo depois do mês, para aceitar contas no fim: "second sunday of may 2027 -1 day"
    $t = strtotime(preg_replace('/^(.* of [a-z]+)/', '$1 ' . $ano, $regra, 1, $n) . ' 12:00');
    if (!$n) {
        return '';
    }
    return $t ? date('Y-m-d', $t) : '';
}

/** Primeiro item da lista que vale no dia (AAAA-MM-DD), com o ano da comemoração, ou null. */
function radar_doodle_do_dia(array $lista, string $dia): ?array
{
    foreach ($lista as $item) {
        // O ano é o da data final: em 29/12/2026 o Ano Novo já é o de 2027.
        foreach ([(int)$dia, (int)$dia + 1] as $ano) {
            $ate = radar_doodle_data((string)($item['ate'] ?? ''), $ano);
            $de = radar_doodle_data((string)($item['de'] ?? ''), $ano);
            if ($de > $ate) {
                $de = radar_doodle_data((string)$item['de'], $ano - 1);
            }
            if ($de !== '' && $ate !== '' && $de <= $dia && $dia <= $ate) {
                return $item + ['ano' => $ano];
            }
        }
    }
    return null;
}

/** HTML do doodle do dia, ou '' para o banner normal. */
function radar_doodle_html(string $dia, string $pasta = __DIR__): string
{
    $lista = json_decode((string)@file_get_contents("$pasta/datas.json"), true);
    $item = is_array($lista) ? radar_doodle_do_dia(array_filter($lista, 'is_array'), $dia) : null;
    if ($item === null) {
        return '';
    }
    $arte = "$pasta/arte/" . basename((string)($item['arte'] ?? ''));
    $larga = (string)@file_get_contents("$arte.svg");
    if (strpos($larga, '<svg') === false) {
        return '';
    }
    $celular = (string)@file_get_contents("$arte-celular.svg");
    $css = (string)@file_get_contents("$pasta/doodle.css");
    $texto = htmlspecialchars((string)($item['texto'] ?? $item['nome'] ?? ''), ENT_QUOTES, 'UTF-8');
    $html = '<div id="doodle" role="img" aria-label="' . $texto . '"' . ($celular !== '' ? ' class="tem-celular"' : '') . '>'
        . "<style>$css</style><div class=\"larga\">$larga</div>" . ($celular !== '' ? "<div class=\"celular\">$celular</div>" : '')
        . '</div><!--/doodle-->';
    return str_replace('{ANO}', (string)$item['ano'], $html);
}

/** Hoje em São Paulo, qualquer que seja o fuso do servidor ou do visitante. */
function radar_doodle_hoje(int $agora): string
{
    return (new DateTime("@$agora"))->setTimezone(new DateTimeZone('America/Sao_Paulo'))->format('Y-m-d');
}
