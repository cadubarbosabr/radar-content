#!/usr/bin/env python3
"""Notícias publicadas que o revisor ainda não viu.
Uso: novas.py            lista até 10: id, endereço
     novas.py --feitas ID [ID...]   registra como vistas"""
import json, os, re, sys, time, urllib.request
SITE = 'https://radar.cadubarbosa.com.br/'
ARQ = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'feitas.json')
feitas = set(json.load(open(ARQ)))
if sys.argv[1:2] == ['--feitas']:
    novos = sys.argv[2:]
    if not novos or not all(re.fullmatch(r'[0-9a-f]{8}', i) for i in novos): sys.exit('id inválido')
    json.dump(sorted(feitas | set(novos)), open(ARQ, 'w')); print(f'{len(novos)} registradas'); sys.exit()
def le(p):
    r = urllib.request.Request(f'{SITE}{p}?r={int(time.time())}', headers={'User-Agent': 'Mozilla/5.0 (X11; Linux x86_64) Chrome/140 Safari/537.36'})
    return urllib.request.urlopen(r, timeout=30).read().decode()
# Os dois meses mais recentes bastam: a coleta só olha as últimas 48 horas
meses = sorted(set(re.findall(r'sitemap-posts-\d{4}-\d\d\.xml', le('sitemap.xml'))))[-2:]
urls = [u for m in reversed(meses) for u in re.findall(r'<loc>([^<]+-[0-9a-f]{8})</loc>', le(m))]
if not urls: sys.exit('o sitemap veio vazio')
novas = [u for u in urls if u[-8:] not in feitas]
print(f'{len(novas)} novas')
for u in novas[:10]: print(u[-8:], u)
