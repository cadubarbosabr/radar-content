# Novo visual e endereços legíveis do Radar

Não altera posts, coletor, RSS nem API. No `default.php` entra só uma linha.

## Instalar na Hostinger (Gerenciador de Arquivos)

**Antes:** baixe uma cópia do `default.php` e do `.htaccess` atuais. São o seu backup.

### 1. Enviar os arquivos
- Na raiz do site (onde está o `default.php`): `materia.php`
- Na pasta `visual` (crie na raiz): `radar-visual.css`, `radar-visual.js`, `materia.css` e `redes.svg`

### 2. Ligar os endereços legíveis
Cole o conteúdo de `htaccess-seo.txt` no início do `.htaccess`.
Teste: abra uma notícia antiga (`/?id=...`). O endereço deve mudar para `/noticia/titulo-...`.

### 3. Ligar o visual
Só depois do teste acima, cole esta linha no `default.php`, logo antes de `</body>`:

```html
<link rel="stylesheet" href="/visual/radar-visual.css?v=2"><script src="/visual/radar-visual.js?v=2" data-noticia></script>
```

Sem `data-noticia`, o visual funciona com os endereços antigos.
Ao trocar os arquivos no futuro, aumente o `v=`.

### 4. Avisar o Google
No Search Console, envie `https://radar.cadubarbosa.com.br/sitemap.xml` e peça indexação de algumas notícias.

## Desfazer
Apague a linha do `default.php` e o bloco do `.htaccess`.

## Bloco "Na prática"
Aparece só quando a notícia tem texto próprio em `Insight:` ou `Na prática:`. As quatro frases padrão
do coletor ficam ocultas (`GENERICOS`, no `materia.php` e no `radar-visual.js`).
