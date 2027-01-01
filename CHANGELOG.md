# Changelog do Radar

Mudanças no portal https://radar.cadubarbosa.com.br, da mais recente para a mais antiga. As datas são de Brasília.

## 01/01/2027

### Aba Briefing aposentada (`coletor/instalar-aposentar-briefing.sh`)
- Os 10 posts que estavam em `Briefing` foram reclassificados nas categorias correspondentes (3 em `Technology`, 3 em `Business`, 2 em `IAM`, 1 em `Cyber` e 1 em `AI`), preservando todos os endereços `/noticia/...`.
- O fallback de categoria em `materia.php` passou de `Briefing` para `Technology`, evitando que a aba volte a aparecer automaticamente.
- A barra de filtros do portal passou a exibir apenas as 8 categorias ativas (`AI`, `Business`, `Consulting`, `Cyber`, `Financial`, `GoodNews`, `IAM`, `Technology`).

### Sites que recusam a leitura não ocupam mais vagas (`coletor/corrigir-sites.php`)
- Techmeme, The Information, Tecnoblog e Bloomberg deixam de gerar rascunhos, porque a matéria original não pode ser lida e a notícia nunca seria publicada.
- Eles continuam contando na importância do assunto, e a vaga vai para outro site com a mesma história, se houver.
- O registro da coleta mostra quantas notícias ficaram de fora por esse motivo. A prova passou de 31 para 39 casos.

## 30/12/2026

### Coleta volta a ter 10 vagas (`harness/instalar-coleta.sh`)
- Rascunho à espera da matéria original não tira mais vaga de notícia nova. Antes, a fila de 20 contava os parados, e a coleta chegou a ter só 6 vagas.
- Todos os rascunhos da fila seguem para o tratamento, e não só os 20 mais recentes. Assim, os parados saem mesmo após 36 horas.
- Com 60 rascunhos na fila, a coleta para e avisa.

## 29/12/2026

### Doodle comemorativo no topo (`doodle/`)
- O topo da página inicial ganha uma arte conforme a data, no horário de São Paulo. Fora das datas, a página fica igual à normal.
- São 13 datas: Ano Novo, Carnaval, Dia da Mulher, Páscoa, Dia das Mães, Dia dos Namorados, São João, Dia dos Pais, Independência, Dia do Programador, Dia das Crianças, Consciência Negra e Natal.
- Uma data nova pede só um item em `datas.json` e a arte. Datas móveis, como Carnaval e Páscoa, já são calculadas.
- `previa.php` simula qualquer data no computador e `testar.php` roda os 129 testes.

### Rascunho em espera não bloqueia mais a notícia (`coletor/corrigir-espera.php`)
- Só notícia no ar barra repetição. Se a mesma história chegar de outro site, ela entra no lugar do rascunho em espera, que é separado sem ser apagado.
- Não há troca quando a versão nova é do mesmo site ou vem do Google Notícias, do Techmeme ou da Bloomberg, que bloqueiam a leitura.
- A prova passou de 24 para 31 casos e agora roda no servidor antes de o coletor ser trocado.
- A notícia do SSD no Windows 11, barrada por engano em 29/12, foi liberada para a coleta seguinte.

## 28/12/2026

### Relógio na Hostinger (`relogio/`)
- O cron da Hostinger passa a poder acionar as rotinas, sem depender do Claude nem do agendador do GitHub. Só funciona depois da chave e da tarefa cron, criadas pelo dono.
- A coleta da manhã passou das 8h05 para as 7h.

### Só publica com a fonte lida (`harness/rascunho/`)
- Notícia cuja matéria original não pôde ser lida fica em espera e é tentada de novo a cada execução. Depois de 36 horas, é separada, sem ser apagada.
- O validador também barra: sem fonte lida, nada vai ao ar.
- A fila passou de 10 para 20 rascunhos, para os que esperam não travarem a coleta.

## 27/12/2026

### Tratamento antes de publicar (`harness/rascunho/`)
- A coleta deixou de publicar sozinha: cria rascunhos no servidor, fora da área pública.
- Produtos de IA e Resumo da Semana também passaram para o GitHub. O Resumo só vai ao ar com o comentário "publicar" do dono na issue da edição.
- Corrigido: novidades de produtos gravadas no mesmo dia da instalação não apareciam no site.
- Tudo roda no GitHub Actions às 8h07 e 20h07, com o Copilot; o Claude saiu da rotina. Uma segunda leitura confere cada afirmação com a fonte.
- Cada rascunho é comparado com a matéria original, reescrito e validado antes de ir ao ar. Fraco ou repetido é separado, sem ser apagado.
- Se a página de uma notícia nova não abrir, a publicação é desfeita e os rascunhos voltam para a fila.

### Harness do Radar (`harness/`)
- **Manual:** regras editoriais e limites, iguais para todas as tarefas.
- **Prova:** 24 casos com erros já corrigidos. Mudança no coletor precisa passar nela.
- **Revisor:** quatro vezes por dia, procura notícias novas, lê a matéria original, melhora título e fato e escreve o "Na prática". Publica sem aprovação prévia, só com o validador aprovado.
- **Validador:** barra número, nome ou citação que não esteja na fonte.
- As 8 notícias da coleta de 27/12 às 13h02 foram as primeiras revisadas.

### Notícias repetidas (`coletor/`)
- Antes de publicar, o coletor compara o título já traduzido com os dos últimos 4 dias. Se a história já saiu por outro veículo, a vaga passa para a próxima notícia.
- Nomes e números pesam mais que palavras comuns. Desdobramentos oficiais, como um alerta da CISA ou uma prisão, continuam saindo.
- Cada notícia barrada aparece na coleta como "REPETIDA".

### Português do Brasil (`coletor/`)
- As traduções passam do português de Portugal para o do Brasil ("controlos" vira controles; "utilizador", usuário; "está a forçar", está forçando).
- O glossário ganhou "frontier model company" e gírias como "AI kids".
- 27 notícias já publicadas foram ajustadas, e três delas ganharam título novo.

### Entrega automática (repositório `radar-scheduler`)
- Os instaladores chegam ao site pelo GitHub Actions, por SSH, sem comandos no computador do dono. O workflow confere a identidade do servidor, o commit e o SHA-256 do arquivo.

## 26/12/2026

### Tradução e fontes brasileiras (`coletor/`)
- **Glossário:** corrige termos e nomes de produtos na tradução automática ("crypto" vira criptomoedas; "startup" não vira mais "inicialização"; Anthropic, Gemini, Perplexity e Claude Code ficam intactos).
- **Falha do tradutor:** a notícia espera a próxima coleta em vez de sair em inglês.
- **Já publicadas:** 34 notícias com título ou texto errado foram consertadas. Os links antigos redirecionam.
- **Fontes:** entraram g1 (Tecnologia e Economia), Folha, Estadão, Valor, Agência Brasil e Olhar Digital. O total foi de 68 para 75.
- **Google Notícias:** fica como reserva, porque traz só o título.
- **Buscas abertas:** DeepSeek, Tesla e SpaceX só aceitam veículos conhecidos.
- **Brasil:** no máximo 4 notícias por coleta, com menos repetição do mesmo assunto. Perguntas e tutoriais ficam de fora.

### Resumo da Semana (`resumo/`)
- Nova área em `/resumo/`, com uma edição por semana e link no menu.
- A edição é preparada às sextas, às 16h37, e só vai ao ar com a aprovação do dono.

### Notícias do Brasil (`coletor/`)
- **Fontes:** entraram Mobile Time, Convergência Digital, Teletime, Finsiders, IT Forum e duas buscas em português no Google Notícias. O total foi de 61 para 68.
- **Vagas:** cada coleta reserva até 2 vagas para o Brasil.
- **Filtro:** entende termos em português, como "vazamento", "ANPD" e "marco legal". "Game" só barra no título, e "deal" deixou de barrar.
- **Categorias:** Financial e Consulting voltaram a receber notícias. GoodNews ganhou regra.
- **Repetições:** histórias brasileiras são comparadas com as dos últimos dias.

### Produtos de IA (`produtos-ia/`)
- Nova área em `/produtos-ia/`, com o histórico de mudanças de 10 fornecedores, sempre com fonte oficial.
- Visão geral, página por fornecedor, linha do tempo com busca e filtro, e prazos que vêm aí.
- Posts oficiais do X, que abrem só no clique.
- Atualização diária por volta das 21h43, gravada direto no `main` depois de passar por um validador.

### Agenda da coleta (repositório `radar-scheduler`)
- **Horário:** de hora em hora para duas vezes por dia, às 8h07 e 20h07.
- **Volume:** de 5 para até 10 notícias por coleta.

### Compartilhamento (`visual/`)
- Botões de WhatsApp, LinkedIn, Facebook, X e e-mail logo abaixo do título, com as logos.

### SEO (`visual/`)
- **Endereços:** `/?id=…` virou `/noticia/titulo-da-materia-…`. Os links antigos redirecionam.
- **Conteúdo:** o texto completo da matéria vem no HTML, com título próprio. Antes, só aparecia via JavaScript.
- **Sitemap e erros:** o sitemap usa os endereços novos, e página inexistente responde 404.

### Visual e leitura (`visual/`)
- **Card:** mostra veículo, horário, fato e link da fonte, sem precisar abrir.
- **Leitura:** painel lateral no computador e tela cheia no celular, com o título uma vez só, fora da imagem.
- **Fonte original:** ganhou um botão de destaque.
- **Lista:** opção de ver a página inicial em Cards ou Lista.
- **Frases repetidas:** a frase em aspas e os textos padrão de "Insight" não aparecem mais nas notícias.
- **"Na prática":** substitui a chamada de "Insight". O bloco só aparece quando há texto específico da notícia.

## Pendências
- Acompanhar o atraso do GitHub: a primeira coleta das 20h07 rodou às 23h28.
- Encontrar uma fonte dedicada a IAM. GoodNews tem regra, mas nenhuma notícia passou nela nos testes.
- Trocar os links antigos do RSS pelos endereços novos.
