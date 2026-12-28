#!/usr/bin/env python3
"""Confere o catalogo.json novo contra o anterior. Uso: validar.py ANTERIOR NOVO
Sai com erro (e a lista de problemas) se algo não puder ir ao ar."""
import json, re, sys, urllib.request, urllib.parse
from datetime import date, datetime, timedelta, timezone
from concurrent.futures import ThreadPoolExecutor

DOMINIOS = {
    'openai': 'openai.com chatgpt.com', 'anthropic': 'anthropic.com claude.com', 'deepseek': 'deepseek.com',
    'google': 'google.dev gemini.google google.com blog.google deepmind.google googleblog.com antigravity.google labs.google notebooklm.google',
    'microsoft': 'microsoft.com github.blog microsoft.ai visualstudio.com', 'amazon': 'amazon.com kiro.dev aboutamazon.com amazon.science',
    'meta': 'fb.com meta.com llama.com', 'xai': 'x.ai', 'mistral': 'mistral.ai', 'alibaba': 'alibabacloud.com qwen.ai alibabagroup.com'}
POST = re.compile(r'https://x\.com/(\w{1,15})/status/(\d{5,25})')
UA = {'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/140 Safari/537.36'}
erros = []
def exige(ok, msg):
    if not ok: erros.append(msg)
def abre(u): return urllib.request.urlopen(urllib.request.Request(u, headers=UA), timeout=20)

velho, novo = (json.load(open(p, encoding='utf-8')) for p in sys.argv[1:3])
hoje = (datetime.now(timezone.utc) - timedelta(hours=3)).date()
chave = lambda m: (m['fornecedor'], m['data'], m['titulo'])
exige(set(novo) == {'atualizado', 'fornecedores', 'mudancas'}, 'campos do arquivo mudaram')
exige(novo['atualizado'] == hoje.isoformat(), f'atualizado deve ser {hoje}')
# Contas e fornecedores são decididos pelo dono do site: a rotina só troca os posts em destaque.
sem = lambda c: [{k: v for k, v in f.items() if k != 'posts'} for f in c['fornecedores']]
exige(sem(velho) == sem(novo), 'fornecedores ou contas do X foram alterados')
antes = {chave(m): m for m in velho['mudancas']}
depois = {chave(m): m for m in novo['mudancas']}
exige(len(depois) == len(novo['mudancas']), 'há mudanças repetidas')
for k, m in antes.items():
    n = depois.get(k)
    exige(n is not None, f'mudança removida: {k}')
    if n: exige({**n, 'post': 0} == {**m, 'post': 0} and (not m.get('post') or n.get('post') == m['post']), f'mudança antiga alterada: {k}')
novas = [m for k, m in depois.items() if k not in antes]
exige(len(novas) <= 15, f'{len(novas)} mudanças novas de uma vez (limite 15)')
CAMPOS = {'fornecedor', 'data', 'tipo', 'produto', 'titulo', 'texto', 'fonte'}
for m in novas:
    k = m.get('titulo', '?')
    exige(CAMPOS <= set(m) <= CAMPOS | {'acao', 'prazo', 'post'} and all(isinstance(v, str) and v.strip() for v in m.values()), f'campos errados: {k}')
    if not CAMPOS <= set(m): continue
    exige(m['tipo'] in ('modelo', 'recurso', 'acesso', 'fim'), f'tipo inválido: {k}')
    exige(len(k) <= 80 and len(m['texto']) <= 280 and len(m.get('acao', '')) <= 160, f'texto longo demais: {k}')
    for c in ('data', 'prazo'):
        if c in m:
            try: d = date.fromisoformat(m[c] if len(m[c]) == 10 else m[c] + '-01')
            except ValueError: exige(False, f'{c} inválida: {k}'); continue
            exige(d <= hoje if c == 'data' else d > hoje and len(m[c]) == 10, f'{c} fora do período: {k}')
            if c == 'data' and len(m[c]) == 10: exige(d >= hoje - timedelta(days=30), f'data com mais de 30 dias: {k}')
    host = urllib.parse.urlsplit(m['fonte'])
    exige(host.scheme == 'https' and any(host.hostname == d or (host.hostname or '').endswith('.' + d) for d in DOMINIOS.get(m['fornecedor'], '').split()), f'fonte não é do fornecedor: {m["fonte"]}')

contas = {f['id']: {x['conta'].lower() for x in f['x']} for f in novo['fornecedores']}
velhos = {u for f in velho['fornecedores'] for u in f.get('posts', [])} | {m.get('post') for m in velho['mudancas']}
posts = [(f['id'], u) for f in novo['fornecedores'] for u in f.get('posts', [])] + [(m['fornecedor'], m['post']) for m in novo['mudancas'] if m.get('post')]
for f in novo['fornecedores']: exige(len(f.get('posts', [])) <= 3 and len(set(f.get('posts', []))) == len(f.get('posts', [])), f'posts demais ou repetidos: {f["id"]}')
def confere_post(p):
    forn, u = p; r = POST.fullmatch(u)
    if not r or r[1].lower() not in contas.get(forn, ()): return f'post de conta fora da lista: {u}'
    if u in velhos: return
    try: autor = json.load(abre('https://publish.x.com/oembed?omit_script=1&url=' + urllib.parse.quote(u, safe='')))['author_url'].rsplit('/', 1)[-1]
    except Exception as e: return f'post não confirmado ({e}): {u}'
    if autor.lower() != r[1].lower(): return f'post é de @{autor}: {u}'
def confere_fonte(u):
    try: abre(u).read(1)
    except Exception as e: return f'fonte não abre ({e}): {u}'
with ThreadPoolExecutor(6) as ex:
    erros += [e for e in list(ex.map(confere_post, set(posts))) + list(ex.map(confere_fonte, {m['fonte'] for m in novas if 'fonte' in m})) if e]
print('\n'.join('ERRO ' + e for e in erros) or f'OK: {len(novas)} mudanças novas')
sys.exit(bool(erros))
