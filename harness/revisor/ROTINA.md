# Rotina do revisor

**Desde 27/12/2026 o ciclo agendado roda no GitHub Actions (`harness/rascunho/tratar.py`).** Esta serve para corrigir o que já está no ar.

Roda depois de cada coleta. Lê `harness/MANUAL.md` antes de tudo.

1. **Achar o que é novo.** `python3 harness/revisor/novas.py` lista até 10. Nenhuma nova: encerrar com uma linha, sem mudar nada.
2. **Ler a fonte.** Abrir a matéria original de cada uma. Se o site bloquear, não insistir nem buscar cópia: corrigir só o português e deixar `pratica` vazio.
3. **Escrever `harness/revisor/revisao.json`**, uma lista com `id`, `titulo`, `fato`, `pratica`, `evidencias` e `alerta`. Campo vazio = não mexer. `evidencias` traz trechos copiados da fonte que sustentam o texto. `alerta` diz se a notícia é fraca ou repetida; o revisor nunca apaga.
4. **Reler como leitor.** O título diz quem fez o quê? O "Na prática" serve só para esta notícia? Se servir para outra, esvaziar.
5. **Montar:** `bash harness/revisor/montar.sh harness/revisor/revisao.json`. Só gera o instalador se o validador aprovar. Reprovou: corrigir o texto, nunca o validador. Depois de duas tentativas, tirar a notícia da revisão.
6. **Entregar.** Commit e push no branch da tarefa, depois `bash harness/revisor/entregar.sh harness/instalar-revisao.sh`. Só vale se terminar em PRONTO. PAROU ou ERRO: não tentar de novo mais de uma vez, e avisar.
7. **Conferir e registrar.** Abrir duas das páginas revisadas. Depois `python3 harness/revisor/novas.py --feitas ID...` com todas as notícias lidas, inclusive as que ficaram sem mudança, commit e push. Avisar o dono em poucas linhas: quantas revisou, alertas e o que ficou de fora.

Mudança no coletor (`radar-cron.php`) não faz parte desta rotina. Ela precisa passar antes em `harness/prova/rodar.php`.

## Limites desta rotina
- Mexer só em `harness/revisor/{revisao,feitas}.json` e `harness/instalar-revisao.sh`. Nunca no manual, na prova, no validador nem nos scripts.
- Disparar só o `entregar.yml`, e só com `harness/instalar-revisao.sh`. Nunca o workflow da coleta.
- Não gravar no `main` nem abrir pull request.
