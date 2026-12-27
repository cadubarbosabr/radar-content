# Harness do Radar

O que fica em volta do modelo para ele trabalhar sozinho com qualidade.

- `MANUAL.md`: regras editoriais e limites, iguais para todas as tarefas.
- `prova/`: erros já corrigidos que não podem voltar. `php prova/rodar.php radar-cron.php` precisa dar APROVADA antes de qualquer mudança no coletor.
- `revisor/`: revisa as notícias depois da coleta. `ROTINA.md` é o passo a passo, `validar.py` barra o que não estiver na fonte e `montar.sh` gera a entrega.
- `revisor/teste-2026-12-27.json`: revisão de teste. **Não publicada.** O revisor ainda não está agendado.

Correção do dono: vira regra no manual e, se for do coletor, caso novo em `prova/casos.json`.
