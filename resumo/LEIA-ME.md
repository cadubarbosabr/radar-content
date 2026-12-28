# Resumo da Semana

Área https://radar.cadubarbosa.com.br/resumo/, com uma edição por semana.

- `index.php`, `estilo.css`, `.htaccess`: a página. Só mudam no site com um novo instalador.
- `edicoes.json`: todas as edições. O site lê a cópia do branch `main` no máximo uma vez por hora e usa a que tiver a `versao` mais nova. Um arquivo inválido é ignorado e o site mantém o anterior.
- `ROTINA.md`: como a tarefa de sexta escreve a edição. Nada vai ao `main` sem a aprovação do dono.
- `validar.py ANTERIOR NOVO`: confere a edição nova. `previa.sh JSON SAIDA.html`: monta a prévia.
- `montar-instalador.sh`: gera o `instalar-resumo.sh` a partir de `instalador-base.sh`.

Para corrigir uma edição publicada, edite o `edicoes.json` no `main` e aumente a `versao`.

## Onde fica a versão atual

Desde 27/12/2026 a automação grava no servidor, e o arquivo do `main` pode estar atrás. Antes de editar à mão, parta do arquivo do servidor e ponha `versao` mais novo que o dele: o site usa o mais novo dos dois, e em empate usa o do servidor.
