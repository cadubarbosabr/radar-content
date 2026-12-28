<?php
// Quarta correção do coletor: português do Brasil nas traduções e dois termos novos no glossário.
// Uso: php corrigir-ptbr.php ENTRADA SAIDA   (a ENTRADA já precisa ter a correção das repetições)
$s = (string)file_get_contents($argv[1]);
if (strpos($s, 'function radar_pt_br') !== false) { echo "O coletor já tem a correção.\n"; exit(3); }
$troca = function (string $de, string $para) use (&$s): void {
    $n = substr_count($s, $de);
    if ($n !== 1) { fwrite(STDERR, "Trecho encontrado {$n} vezes: " . substr($de, 0, 90) . "\n"); exit(2); }
    $s = str_replace($de, $para, $s);
};
$funcao = trim(substr((string)file_get_contents(__DIR__ . '/pt-br.inc.php'), 5));
$troca("            }\n        }\n    }\n    return \$pt;\n}\n", "            }\n        }\n    }\n    return radar_pt_br(\$pt);\n}\n\n" . $funcao . "\n");
$troca("        '/\\bheadless\\b/i' =>", <<<'N'
        '/\bfrontier(?: AI)? model (?:company|maker|developer|lab)\b/i' => [['/\b(empresa|desenvolvedora|fabricante|laboratório) (?:de )?modelos? de (?:IA de )?fronteira\b/iu', '$1 de modelos de IA de ponta']],
        '/\bAI (?:kids|kiddies|crowd|folks|bros)\b/i' => [['/\b(?:as|os) (?:crianças|garotos|meninos|miúdos|irmãos) d[ae] IA\b/iu', 'as empresas de IA']],
        '/\bheadless\b/i' =>
N);
$s = str_replace("'/\\bheadless\\b/i' =>\n", "'/\\bheadless\\b/i' =>", $s);
file_put_contents($argv[2], $s);
echo "Correção aplicada.\n";
