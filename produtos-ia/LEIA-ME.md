# Produtos de IA

Área do Radar em `/produtos-ia/`: histórico das mudanças oficiais nos produtos de IA, separado por fornecedor.

| Endereço | Conteúdo |
|---|---|
| `/produtos-ia/` | Prazos próximos e as três últimas mudanças de cada fornecedor |
| `/produtos-ia/openai` | Histórico completo do fornecedor, por mês |
| `/produtos-ia/tudo` | Todos, por data. Aceita `?q=` e `?tipo=` |
| `/produtos-ia/sitemap.xml` | Sitemap da área |

## Como acrescentar uma mudança

Inclua um item em `mudancas`, no `catalogo.json`, e troque a data em `atualizado`. A ordem não importa.

- `tipo`: `modelo`, `recurso`, `acesso` (acesso e preço) ou `fim` (encerramento).
- `data`: dia do anúncio (`2026-12-21`) ou só o mês (`2026-12`) quando a fonte não informa o dia.
- `fonte`: página oficial do fornecedor, em https. Obrigatória.
- `acao`: opcional, o que o leitor precisa fazer.
- `prazo`: opcional, data futura. Aparece em "Prazos que vêm aí" até vencer.

Critério: só mudanças relevantes publicadas pelo próprio fornecedor. Resultados de benchmark não entram.

## Atualização pelo GitHub

O site consulta, no máximo uma vez por hora, o `produtos-ia/catalogo.json` do branch `main` deste repositório.
Se ele for válido e tiver `atualizado` mais recente que o arquivo instalado, passa a valer. Se falhar, o site continua com o que já tem.

## Posts do X

Cada fornecedor tem `x` (contas oficiais) e `posts` (até três posts em destaque, do mais novo para o mais antigo). Cada mudança pode ter `post`, com o anúncio no X. Formato: `https://x.com/conta/status/123`.

Os posts são incorporados um a um, pelo widget oficial. A linha do tempo de perfil não é usada porque está quebrada no próprio X (erro `hydrateRoot is not a function`, visto em 26/12/2026).
O `.htaccess` desta pasta libera `platform.twitter.com` só nesta área.

## Rotina diária

Uma tarefa agendada do Claude acrescenta mudanças e posts ao `catalogo.json` do `main`, uma vez por dia.
Antes de gravar, ela roda `validar.py ANTERIOR NOVO`, que barra fonte fora do domínio do fornecedor, post de conta não mapeada e alteração do histórico. Contas e fornecedores só mudam à mão.

## Onde fica a versão atual

Desde 27/12/2026 a automação grava no servidor, e o arquivo do `main` pode estar atrás. Antes de editar à mão, parta do arquivo do servidor e ponha `atualizado` mais novo que o dele: o site usa o mais novo dos dois, e em empate usa o do servidor.
