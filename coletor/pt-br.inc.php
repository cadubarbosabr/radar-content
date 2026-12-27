<?php
/**
 * O tradutor mistura português de Portugal: passa para o do Brasil. Só palavras sem duplo sentido.
 */
function radar_pt_br(string $t): string
{
    static $map = [
        'mil milhões' => 'bilhões', 'médio oriente' => 'Oriente Médio', 'palavras-passe' => 'senhas', 'palavra-passe' => 'senha',
        'controlos' => 'controles', 'controlo' => 'controle', 'utilizadores' => 'usuários', 'utilizadoras' => 'usuárias', 'utilizadora' => 'usuária', 'utilizador' => 'usuário',
        'ficheiros' => 'arquivos', 'ficheiro' => 'arquivo', 'nos ecrãs' => 'nas telas', 'dos ecrãs' => 'das telas', 'os ecrãs' => 'as telas', 'ecrãs' => 'telas', 'no ecrã' => 'na tela', 'do ecrã' => 'da tela', 'o ecrã' => 'a tela', 'ecrã' => 'tela', 'telemóveis' => 'celulares', 'telemóvel' => 'celular',
        'equipas' => 'equipes', 'facto' => 'fato', 'factos' => 'fatos', 'contactos' => 'contatos', 'contacto' => 'contato', 'contactar' => 'contatar', 'contactou' => 'contatou',
        'registar' => 'registrar', 'registou' => 'registrou', 'registaram' => 'registraram', 'registado' => 'registrado', 'registados' => 'registrados', 'registada' => 'registrada', 'registadas' => 'registradas',
        'partilhar' => 'compartilhar', 'partilhou' => 'compartilhou', 'partilharam' => 'compartilharam', 'partilhado' => 'compartilhado', 'partilhados' => 'compartilhados', 'partilhada' => 'compartilhada', 'partilhadas' => 'compartilhadas',
        'planear' => 'planejar', 'planeia' => 'planeja', 'planeiam' => 'planejam', 'planeou' => 'planejou', 'planeado' => 'planejado', 'planeada' => 'planejada', 'planeamento' => 'planejamento',
        'aceder aos' => 'acessar os', 'aceder às' => 'acessar as', 'aceder ao' => 'acessar o', 'aceder à' => 'acessar a', 'aceder a' => 'acessar',
        'bónus' => 'bônus', 'prémio' => 'prêmio', 'prémios' => 'prêmios', 'género' => 'gênero', 'milénio' => 'milênio', 'hidrogénio' => 'hidrogênio', 'polónia' => 'Polônia', 'roménia' => 'Romênia', 'moscovo' => 'Moscou', 'vietname' => 'Vietnã', 'do irão' => 'do Irã', 'no irão' => 'no Irã', 'ao irão' => 'ao Irã', 'electricidade' => 'eletricidade', 'directivas' => 'diretivas', 'directiva' => 'diretiva',
    ];
    $case = static fn(string $from, string $to): string => mb_strtoupper(mb_substr($from, 0, 1)) === mb_substr($from, 0, 1) ? mb_strtoupper(mb_substr($to, 0, 1)) . mb_substr($to, 1) : $to;
    foreach ($map as $pt => $br) {
        if (mb_stripos($t, $pt) !== false) {
            $t = preg_replace_callback('/(?<!\p{L})' . $pt . '(?!\p{L})/iu', static fn(array $m): string => $case($m[0], $br), $t) ?? $t;
        }
    }
    $t = preg_replace('/\b([Ee])quipa\b(?= (de|do|da|dos|das|que|está|foi)\b)/u', '$1quipe', $t) ?? $t;
    $t = preg_replace('/\b(da|na|uma|sua|pela|nossa) equipa\b/u', '$1 equipe', $t) ?? $t;
    $t = preg_replace('/(?<=\p{L})ó(?=nic[oa]s?\b|mic[oa]s?\b|men[oa]s?\b|nim[oa]s?\b|nom[oa]s?\b)/u', 'ô', $t) ?? $t; // económico, eletrónico, fenómeno
    $t = preg_replace('/\b([Aa]cad|[Pp]ol|[Ee]pid)émic/u', '$1êmic', $t) ?? $t;
    // "está a forçar" => "está forçando"
    $ger = ['ar' => 'ando', 'er' => 'endo', 'ir' => 'indo'];
    return preg_replace_callback('/\b(est(?:á|ão|ava|avam|ar|aria|ariam|ará|arão|eja|ejam|ive|iveram|eve)) a (?!(?:mulher|militar|lugar|popular|titular)\b)(\p{L}{2,})(ar|er|ir)\b/iu', static fn(array $m): string => $m[1] . ' ' . $m[2] . $ger[$m[3]], $t) ?? $t;
}
