#!/usr/bin/env python3
"""Separa a saída do instalar-leitura.sh. Uso: leitura.py LOG AREA PASTA
Grava servidor.json (o que está no servidor), anterior.json (o que o site mostra) e, no resumo, noticias.json."""
import base64, gzip, json, os, sys, urllib.request
log, area, pasta = sys.argv[1:]
os.makedirs(pasta, exist_ok=True)
L = {l.split(':', 1)[0]: l.split(':', 1)[1].strip() for l in open(log) if l.startswith(('DADOS:', 'NOTICIAS:'))}
arq, campo = {'produtos-ia': ('catalogo.json', 'atualizado'), 'resumo': ('edicoes.json', 'versao')}[area]
srv = base64.b64decode(L['DADOS']); open(f'{pasta}/servidor.json', 'wb').write(srv)
main = urllib.request.urlopen(f'https://raw.githubusercontent.com/cadubarbosabr/radar-content/main/{area}/{arq}', timeout=30).read()
# Vale o mais novo. No empate de data, vale o do GitHub se ele tiver tudo o que o servidor tem e algo mais
M, S = json.loads(main), json.loads(srv)
chaves = lambda c: {(m['fornecedor'], m['data'], m['titulo']) for m in c['mudancas']} if 'mudancas' in c else {e['fim'] for e in c['edicoes']}
vale = main if M[campo] > S[campo] or M[campo] == S[campo] and chaves(M) > chaves(S) else srv
open(f'{pasta}/anterior.json', 'wb').write(vale)
print(f'Leitura: vale o arquivo do {"GitHub" if vale is main else "servidor"}, {campo} {json.loads(vale)[campo]}')
if 'NOTICIAS' in L:
    n = json.loads(gzip.decompress(base64.b64decode(L['NOTICIAS']))); json.dump(n, open(f'{pasta}/noticias.json', 'w'), ensure_ascii=False)
    print(len(n), 'notícias lidas')
