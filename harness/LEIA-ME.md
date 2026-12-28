# Harness do Radar

O que fica em volta do modelo para ele trabalhar sozinho com qualidade.

- `MANUAL.md`: regras editoriais e limites, iguais para todas as tarefas.
- `prova/`: erros já corrigidos que não podem voltar. `php prova/rodar.php radar-cron.php` precisa dar APROVADA antes de qualquer mudança no coletor.
- `revisor/`: corrige notícias que já estão no ar. `ROTINA.md` é o passo a passo, `validar.py` barra o que não estiver na fonte e `montar.sh` gera a entrega.
- `revisor/teste-2026-12-27.json`: a primeira revisão, publicada em 27/12/2026.
- `rascunho/`: a coleta só cria rascunhos, e nada vai ao ar sem ser tratado e aprovado no validador. Roda no GitHub Actions (`publicar.yml` do `radar-scheduler`), com o Copilot em `tratar.py`.

Correção do dono: vira regra no manual e, se for do coletor, caso novo em `prova/casos.json`.

## Produtos de IA e Resumo da Semana

Rodam no `radar-scheduler` (`produtos.yml` e `semana.yml`), com estas peças:

- `produtos.py` e `semana.py`: leem as fontes, pedem o texto ao Copilot, conferem trechos e números e chamam o `validar.py` de cada área.
- `ia.py`: conversa com o modelo. `servidor.sh`: roda um script no servidor pela chave do workflow.
- `instalar-leitura.sh` e `leitura.py`: trazem o arquivo do servidor e as notícias. `montar-json.py` e `instalador-json.sh`: entregam com backup, conferência da página e volta automática.
