# Rotina do revisor

Roda depois de cada coleta. Lê `harness/MANUAL.md` antes de tudo.

1. **Achar o que é novo.** Notícias do `rss.xml` do Radar que ainda não estão em `harness/revisor/feitas.json`, no máximo 10. Nenhuma nova: encerrar sem avisar.
2. **Ler a fonte.** Abrir a matéria original de cada uma. Se o site bloquear, não insistir nem buscar cópia: corrigir só o português e deixar `pratica` vazio.
3. **Escrever `revisao.json`**, uma lista com `id`, `titulo`, `fato`, `pratica`, `evidencias` e `alerta`. Campo vazio = não mexer. `evidencias` traz trechos copiados da fonte que sustentam o texto. `alerta` diz se a notícia é fraca ou repetida; o revisor nunca apaga.
4. **Reler como leitor.** O título diz quem fez o quê? O "Na prática" serve só para esta notícia? Se servir para outra, esvaziar.
5. **Montar:** `bash harness/revisor/montar.sh revisao.json`. Só gera o instalador se o validador aprovar. Reprovou: corrigir o texto, nunca o validador. Depois de duas tentativas, tirar a notícia da revisão.
6. **Entregar** pelo workflow `entregar.yml` do `radar-scheduler`, com commit e SHA-256. Só vale se terminar em PRONTO.
7. **Registrar** os ids em `feitas.json` e avisar o dono em poucas linhas: quantas revisou, alertas e o que ficou de fora.

Mudança no coletor (`radar-cron.php`) não faz parte desta rotina. Ela precisa passar antes em `harness/prova/rodar.php`.
