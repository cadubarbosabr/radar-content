# Doodle do topo

O topo da página inicial ganha uma arte comemorativa conforme a data, no horário de São Paulo. Fora das datas, o banner fica igual ao normal.

## Cadastrar uma data
1. Desenhe a arte e salve em `arte/`:
   - `nome.svg`: 2560 × 154, centralizada. O espaço livre fica entre a marca e a busca, de 245 a 780 px em uma tela de 1440 (centro em x = 1075).
   - `nome-celular.svg` (opcional): 1000 × 300, alinhada por baixo e pelo centro. Aparece até 999 px de largura, em uma faixa de 84 px que o topo ganha.
2. Acrescente um item em `datas.json`:

```json
{"nome": "Páscoa", "de": "pascoa-2", "ate": "pascoa", "arte": "pascoa", "texto": "Feliz Páscoa"}
```

- `de` e `ate` aceitam `12-29` (mês-dia), `pascoa-47` (dias antes ou depois da Páscoa), `dia-256` (do ano) ou `second sunday of may -1 day`. Os dois dias entram no período, que pode virar o ano.
- `texto` é lido por leitores de tela. `{ANO}`, no texto ou na arte, vira o ano da data final.
- Se dois períodos coincidirem, vale o primeiro da lista.
- Use nomes de `id` e de classe próprios em cada SVG e animações de até 5 segundos.

## Ver no computador
Precisa de PHP e internet. A prévia usa o site no ar e não altera nada nele.

```bash
PHP_CLI_SERVER_WORKERS=8 php -S localhost:8000 doodle/previa.php
```

Abra `http://localhost:8000/?data=2026-12-31` e troque a data. No Windows, tire `PHP_CLI_SERVER_WORKERS=8`.

## Testar
```bash
php doodle/testar.php
```

## Ligar no site
Uma linha no `default.php`, logo depois da abertura do `<header>` e na mesma linha do primeiro `<div>`:

```php
<?php try { if (is_file(__DIR__ . '/doodle/doodle.php')) { require_once __DIR__ . '/doodle/doodle.php'; echo radar_doodle_html(radar_doodle_hoje(time())); } } catch (Throwable $e) {} ?>
```

`previa.php`, `testar.php` e este arquivo não vão para o site.
