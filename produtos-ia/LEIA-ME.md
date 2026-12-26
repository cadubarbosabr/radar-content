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
