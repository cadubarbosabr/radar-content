#!/usr/bin/env python3
"""Confere o edicoes.json novo contra o que está no ar. Uso: validar.py ANTERIOR NOVO
Sai com erro (e a lista de problemas) se algo não puder ir ao ar."""
import json, re, sys, urllib.request, urllib.error
from datetime import date, datetime, timedelta, timezone
from concurrent.futures import ThreadPoolExecutor

RADAR = 'https://radar.cadubarbosa.com.br/noticia/'
UA = {'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/140 Safari/537.36'}
CAMPOS = {'inicio', 'fim', 'titulo', 'resumo', 'total', 'dias', 'historias', 'agenda', 'mais'}
LISTAS = {'dias': ({'data', 'texto'}, 3, 7), 'historias': ({'tema', 'titulo', 'texto', 'muda', 'falta', 'fontes'}, 4, 7),
          'agenda': ({'quando', 'texto'}, 2, 5), 'mais': ({'titulo', 'tema', 'url'}, 0, 8)}
erros = []
def exige(ok, msg):
    if not ok: erros.append(msg)
def cabe(s, n, onde): exige(isinstance(s, str) and 0 < len(s.strip()) <= n, f'{onde}: vazio ou com mais de {n} caracteres')

velho, novo = (json.load(open(p, encoding='utf-8')) for p in sys.argv[1:3])
agora = datetime.now(timezone.utc) - timedelta(hours=3)
hoje = agora.date()
exige(set(novo) == {'versao', 'edicoes'}, 'campos do arquivo mudaram')
exige(re.fullmatch(r'\d{4}-\d\d-\d\dT\d\d:\d\d', novo['versao']) and velho['versao'] < novo['versao'] <= agora.strftime('%Y-%m-%dT%H:%M'), 'versao deve ser a hora de agora em Brasília e maior que a anterior')
antes, depois = ({e['fim']: e for e in c['edicoes']} for c in (velho, novo))
exige(len(depois) == len(novo['edicoes']), 'há edições repetidas')
for f, e in antes.items(): exige(depois.get(f) == e, f'edição antiga alterada ou removida: {f}')
novas = [e for f, e in depois.items() if f not in antes]
exige(len(novas) == 1, f'{len(novas)} edições novas (deve ser 1)')
links = set()
for e in novas:
    if set(e) != CAMPOS: exige(False, f'campos da edição: {set(e) ^ CAMPOS}'); continue
    ini, fim = date.fromisoformat(e['inicio']), date.fromisoformat(e['fim'])
    exige(ini == date.fromisoformat(max(antes)) + timedelta(days=1), 'inicio deve ser o dia seguinte ao fim da última edição')
    exige(ini < fim <= hoje, 'período inválido')
    exige(isinstance(e['total'], int) and e['total'] > 0, 'total deve ser o número de notícias do período')
    cabe(e['titulo'], 80, 'título'); cabe(e['resumo'], 300, 'resumo')
    ruim = False
    for k, (campos, a, b) in LISTAS.items():
        exige(a <= len(e[k]) <= b, f'{k}: {len(e[k])} itens (de {a} a {b})')
        for i in e[k]:
            if set(i) != campos: exige(False, f'{k}: campos errados'); ruim = True
    if ruim: continue
    datas = [d['data'] for d in e['dias']]
    exige(datas == sorted(set(datas)) and all(e['inicio'] <= d <= e['fim'] for d in datas), 'dias fora de ordem ou do período')
    for d in e['dias']: cabe(d['texto'], 130, f'dia {d["data"]}')
    for h in e['historias']:
        t = h['titulo']
        cabe(t, 80, 'título de história'); cabe(h['tema'], 30, f'tema de "{t}"')
        exige(1 <= len(h['texto']) <= 3, f'parágrafos demais: {t}')
        for p in h['texto']: cabe(p, 420, f'parágrafo de "{t}"')
        cabe(h['muda'], 260, f'muda de "{t}"'); cabe(h['falta'], 160, f'falta de "{t}"')
        exige(1 <= len(h['fontes']) <= 4 and any(not f['url'].startswith(RADAR) for f in h['fontes']), f'falta fonte original: {t}')
        links |= {f['url'] for f in h['fontes']}
        exige(all(set(f) == {'nome', 'url'} and f['nome'] for f in h['fontes']), f'fonte incompleta: {t}')
    for a in e['agenda']: cabe(a['quando'], 30, 'agenda'); cabe(a['texto'], 160, 'agenda')
    for m in e['mais']:
        cabe(m['titulo'], 100, 'também foi notícia'); exige(m['url'].startswith(RADAR), f'link fora do Radar: {m["url"]}'); links.add(m['url'])
    txt = json.dumps(e, ensure_ascii=False)
    exige(not re.search(r'[—–]|<\w|https?://news\.google\.com', txt), 'travessão, HTML ou link do Google Notícias no texto')
def confere(u):
    if not u.startswith('https://'): return f'link sem https: {u}'
    try: urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=20); return
    except urllib.error.HTTPError as x:
        if u.startswith(RADAR) or x.code not in (401, 402, 403, 429): return f'link responde {x.code}: {u}'
        print(f'AVISO: {u} respondeu {x.code} (site bloqueia robôs); confira se o endereço está certo')
    except Exception as x: return f'link não abre ({x}): {u}'
with ThreadPoolExecutor(8) as ex: erros += [x for x in ex.map(confere, links) if x]
print('\n'.join(erros) if erros else 'OK'); sys.exit(bool(erros))
