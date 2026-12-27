#!/usr/bin/env python3
"""Gera o instalador de um arquivo de dados. Uso: montar-json.py AREA NO_SERVIDOR.json NOVO.json SAIDA.sh"""
import base64, hashlib, html, io, json, os, sys, tarfile
area, antes, novo, saida = sys.argv[1:]
arq = {'produtos-ia': 'catalogo.json', 'resumo': 'edicoes.json'}[area]
a, n = open(antes, 'rb').read(), open(novo, 'rb').read()
ja, jn = json.loads(a), json.loads(n)
if area == 'resumo':
    e = max(jn['edicoes'], key=lambda e: e['fim']); pagina, prova = 'resumo/' + e['fim'], [e['titulo']] + [h['titulo'] for h in e['historias']]
else:
    ja = {m['titulo'] for m in ja['mudancas']}; pagina, prova = 'produtos-ia/tudo', [m['titulo'] for m in jn['mudancas'] if m['titulo'] not in ja]
if not prova: sys.exit('ERRO: não há nada novo para entregar.')
sha = lambda b: hashlib.sha256(b).hexdigest()
arqs = {arq: n, 'prova.txt': ('\n'.join(html.escape(t).replace('&#x27;', '&#039;') for t in prova) + '\n').encode(),
        'config': f'AREA={area}\nARQ={arq}\nANTES={sha(a)}\nDEPOIS={sha(n)}\nPAGINA={pagina}\n'.encode()}
b = io.BytesIO()
with tarfile.open(fileobj=b, mode='w:gz') as t:
    for k, v in arqs.items(): i = tarfile.TarInfo(k); i.size = len(v); t.addfile(i, io.BytesIO(v))
base = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'instalador-json.sh')).read()
open(saida, 'w').write(base + '#PACOTE\n' + base64.encodebytes(b.getvalue()).decode())
