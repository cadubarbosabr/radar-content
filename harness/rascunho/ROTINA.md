# Rotina: tratar antes de publicar

**Desde 27/12/2026 quem executa é o `publicar.yml` do `radar-scheduler`, às 8h07 e 20h07 de Brasília, com o Copilot (`tratar.py`).** Este passo a passo serve para fazer o ciclo à mão se o GitHub falhar.

Nada vai ao ar sem tratamento. Ler `harness/MANUAL.md` antes de tudo; ele vale inteiro aqui, com uma diferença: rascunho fraco ou repetido é separado antes de sair. Notícia que já está no ar continua sem poder ser apagada.

`P` é uma pasta no scratchpad, fora do repositório, que é público.

1. **Coletar.** `bash harness/rascunho/rodar.sh harness/instalar-coleta.sh P`. Coleta até 10 rascunhos, sem contar os que esperam a fonte, e traz todos para `P`. Com 60 na fila, a coleta para. Nenhum rascunho: ir ao passo 7.
2. **Ler a fonte** de cada um. Bloqueada: não contornar e não publicar. Deixar fora da lista, para esperar a próxima execução; depois de 36 horas, separar. Enquanto espera, se a mesma história chegar de outro site legível, o coletor troca um pelo outro (`TROCADA` no log).
3. **Decidir.** Separar (`descartar`, com `motivo`) o que for fraco, repetido ou não disser o que aconteceu. Comparar com as notícias no ar dos últimos 4 dias, inclusive de outros veículos.
4. **Escrever `harness/rascunho/tratamento.json`:** lista com `id`, `acao` (`publicar` ou `descartar`), `motivo`, `titulo`, `fato`, `pratica`, `evidencias` e `alerta`. Para publicar, título e fato são obrigatórios. Rascunho fora da lista espera a próxima execução.
5. **Montar.** `bash harness/rascunho/montar.sh harness/rascunho/tratamento.json P`. Reprovou: corrigir o texto, nunca o validador. Depois de duas tentativas, tirar da lista.
6. **Publicar.** Commit e push, depois `bash harness/rascunho/rodar.sh harness/instalar-publicacao.sh`. Só vale com PRONTO. PAROU ou ERRO: conferir o que aconteceu, tentar no máximo mais uma vez e avisar.
7. **Revisar depois.** Abrir cada página publicada e ler como leitor. Erro: corrigir por `harness/revisor` (passos 3 a 6 da rotina de lá). Registrar os ids com `novas.py --feitas`. O que `novas.py` ainda listar entrou sem tratamento: revisar e avisar.
8. **Avisar o dono:** publicadas, separadas com o motivo, em espera e o que falhou. Erro que se repete vira proposta de regra no manual.

Se a execução falhar, os rascunhos esperam a próxima. Nunca publicar sem tratar para não deixar o site parado.

## Limites
- Mexer só em `harness/rascunho/tratamento.json`, `harness/instalar-publicacao.sh` e nos arquivos que a rotina do revisor permite.
- Disparar só o `entregar.yml`, com `instalar-coleta.sh`, `instalar-publicacao.sh` ou `instalar-revisao.sh`.
- Não gravar no `main` nem abrir pull request.
