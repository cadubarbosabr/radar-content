#!/usr/bin/env python3
"""Confere o tratamento dos rascunhos antes de publicar. Uso: validar.py TRATAMENTO.json PASTA_RASCUNHOS
Usa as mesmas regras do revisor (harness/revisor/validar.py), mas lê o rascunho em vez da página do site."""
import glob, hashlib, json, os, re, sys
from concurrent.futures import ThreadPoolExecutor
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'revisor'))
import validar as regras

CAMPOS = regras.CAMPOS | {'acao', 'motivo'}
baixa_da_rede = regras.baixa

def le_rascunhos(pasta):
    r = {}
    for f in glob.glob(os.path.join(pasta, '20*.md')):
        nome = os.path.basename(f)
        r[hashlib.md5(nome.encode()).hexdigest()[:8]] = open(f, encoding='utf-8').read()
    return r

def confere(r, rascunhos):
    if set(r) != CAMPOS: return [f'campos errados: {set(r) ^ CAMPOS}'], ''
    if r['id'] not in rascunhos: return ['rascunho não encontrado'], ''
    if r['acao'] == 'descartar':
        return ([] if len(r['motivo']) >= 15 else ['falta dizer por que foi descartada']), 'separada'
    if r['acao'] != 'publicar': return [f'ação desconhecida: {r["acao"]}'], ''
    if not r['titulo'] or not r['fato']: return ['título e fato são obrigatórios: nada sai sem tratamento'], ''
    erros, nota = regras.confere({k: r[k] for k in regras.CAMPOS})
    if nota != 'fonte lida': erros.append('a matéria original não foi lida: o rascunho espera')
    return erros, nota

def principal():
    itens, rascunhos = json.load(open(sys.argv[1], encoding='utf-8')), le_rascunhos(sys.argv[2])
    def baixa(u):  # a "página do Radar" passa a ser o rascunho
        if not u.startswith(regras.RADAR): return baixa_da_rede(u)
        md = rascunhos.get(u[len(regras.RADAR):])
        if md is None: return 404, ''
        corpo = regras.html.escape(md.split('\n### ', 1)[-1], quote=False)
        corpo = re.sub(r'\[([^\]]*)\]\(((?:https?://)[^)\s]+)\)', lambda m: f'<a href="{m[2]}">{m[1]}</a>', corpo)
        return 200, f'<article>{corpo}</article>'
    regras.baixa = baixa
    ids = [r.get('id') for r in itens]
    ruim = not itens or len(ids) != len(set(ids))
    if ruim: print('lista vazia ou com notícia repetida')
    with ThreadPoolExecutor(8) as ex:
        for r, (erros, nota) in zip(itens, ex.map(lambda r: confere(r, rascunhos), itens)):
            print('REPROVADA' if erros else 'ok', r.get('id'), nota)
            for x in erros: print('   -', x); ruim = True
    for i in sorted(set(rascunhos) - set(ids)): print('esperando', i, 'fica para a próxima execução')
    print('TRATAMENTO REPROVADO' if ruim else f'TRATAMENTO APROVADO: {len(itens)} notícias')
    return 1 if ruim else 0

if __name__ == '__main__': sys.exit(principal())
