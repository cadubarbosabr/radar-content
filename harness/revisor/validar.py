#!/usr/bin/env python3
"""Confere uma revisão antes de ela ir ao site. Uso: validar.py REVISAO.json
Lê sozinho a página do Radar e a matéria original: o que não estiver em uma delas não passa."""
import html, json, re, sys, unicodedata, urllib.request
from concurrent.futures import ThreadPoolExecutor

RADAR = 'https://radar.cadubarbosa.com.br/noticia/x-'
UA = {'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/140 Safari/537.36'}
CAMPOS = {'id', 'titulo', 'fato', 'pratica', 'evidencias', 'alerta'}
PRONTAS = r'sinais como este|refor[çc]a a (urg|import)|(é|torna-se) (fundamental|essencial|crucial)|ficar? (de olho|atent)|nunca foi tão|em um mundo|cenário cada vez|vale acompanhar'
PORTUGAL = r'controlos?|utilizador\w*|ficheiros?|ecrãs?|telemóve\w+|equipas|est(?:á|ão) a \w{2,}[aei]r'
# Palavras com maiúscula que podem aparecer sem estar na fonte
LIVRES = set('brasil eua ia radar estados unidos coreia china holanda golfo receita federal pix lgpd anpd'.split())

def baixa(u):
    try:
        with urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=25) as r:
            return r.status, r.read(3_000_000).decode('utf-8', 'replace')
    except urllib.error.HTTPError as e: return e.code, ''
    except Exception: return 0, ''
def texto(h):
    h = re.sub(r'<(script|style|svg|noscript)\b.*?</\1>', ' ', h, flags=re.S)
    return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', ' ', h))).replace('’', "'").strip()
def raso(t): return ''.join(c for c in unicodedata.normalize('NFKD', t.lower()) if not unicodedata.combining(c))
def numeros(t): return {re.sub(r'[.,](?=\d{3}\b)', '', n).replace(',', '.') for n in re.findall(r'\d+(?:[.,]\d+)*', t)}

def confere(r):
    e = []
    if set(r) != CAMPOS: return [f'campos errados: {set(r) ^ CAMPOS}'], ''
    if not re.fullmatch(r'[0-9a-f]{8}', r['id']): return ['id inválido'], ''
    cod, pag = baixa(RADAR + r['id'])
    art = re.search(r'<article.*?</article>', pag, re.S)
    if cod != 200 or not art: return [f'a página do Radar respondeu {cod}'], ''
    post = texto(art[0])
    links = [html.unescape(u) for u in re.findall(r'href="(https?://[^"]+)"', art[0])]
    fora = [u for u in links if not re.match(r'https?://([\w-]+\.)*(cadubarbosa\.com\.br|facebook\.com|linkedin\.com|whatsapp\.com|wa\.me|x\.com|twitter\.com)/', u)]
    cod, bruto = baixa(fora[0]) if fora else (0, '')
    fonte = texto(bruto) if cod == 200 else ''
    lida = len(fonte) > 1500 and 'not a robot' not in fonte
    if not lida: fonte = ''
    base = post + ' ' + fonte
    novo = ' '.join((r['titulo'], r['fato'], r['pratica']))
    for campo, maximo in (('titulo', 90), ('fato', 420), ('pratica', 260)):
        if len(r[campo]) > maximo: e.append(f'{campo} com {len(r[campo])} caracteres (máximo {maximo})')
        if re.search(r'["—–<>\n]|https?://', r[campo]): e.append(f'{campo}: aspas duplas, travessão, HTML ou link')
    if not (r['titulo'] or r['fato'] or r['pratica'] or r['alerta']): e.append('revisão vazia')
    if r['pratica'] and not lida: e.append('"Na prática" sem a fonte ter sido lida')
    if re.search(PRONTAS, r['pratica'], re.I): e.append('"Na prática" com frase pronta')
    if re.search(rf'\b({PORTUGAL})\b', novo, re.I): e.append('português de Portugal')
    falta = numeros(novo) - numeros(base)
    if falta: e.append(f'número que não está na fonte: {sorted(falta)}')
    rb = raso(base)
    nomes = {n for n in re.findall(r"(?<![.!?] )(?<!^)\b[A-Z][\w-]*[A-Za-z0-9]\b", ' '.join(re.sub(r'^\S+', '', x) for x in (r['titulo'], r['fato'], r['pratica'])))}
    falta = {n for n in nomes if raso(n) not in rb and raso(n).rstrip('s') not in rb and raso(n) not in LIVRES}
    if falta: e.append(f'nome que não está na fonte: {sorted(falta)}')
    if (r['fato'] or r['pratica']) and lida and not r['evidencias']: e.append('falta o trecho da fonte que sustenta o texto')
    for t in r['evidencias']:
        if len(t) < 25 or raso(t.replace('’', "'")) not in raso(fonte): e.append(f'trecho não encontrado na fonte: "{t[:70]}"')
    return e, 'fonte lida' if lida else f'fonte bloqueada ou sem texto ({cod})'

if __name__ == '__main__':
    revisao = json.load(open(sys.argv[1], encoding='utf-8'))
    ids = [r.get('id') for r in revisao]
    ruim = len(ids) != len(set(ids))
    if ruim: print('há notícia repetida na revisão')
    with ThreadPoolExecutor(8) as ex:
        for r, (erros, nota) in zip(revisao, ex.map(confere, revisao)):
            print(('REPROVADA' if erros else 'ok'), r.get('id'), nota)
            for x in erros: print('   -', x); ruim = True
    print('REVISÃO REPROVADA' if ruim else f'REVISÃO APROVADA: {len(revisao)} notícias')
    sys.exit(1 if ruim else 0)
