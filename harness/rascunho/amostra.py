#!/usr/bin/env python3
"""Cria rascunhos de teste a partir de notícias que já estão no ar. Uso: amostra.py PASTA ID [ID...]"""
import html, os, re, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'revisor'))
from validar import RADAR, baixa, texto
os.makedirs(sys.argv[1], exist_ok=True)
for n, i in enumerate(sys.argv[2:]):
    a = re.search(r'<article.*?</article>', baixa(RADAR + i)[1], re.S)[0]
    t, f = texto(re.search(r'<h1>(.*?)</h1>', a)[1]).replace('"', ''), texto(re.search(r'<p class="lead">(.*?)</p>', a, re.S)[1])
    u = html.unescape(re.search(r'<a class="cta" href="([^"]+)"', a)[1])
    open(f'{sys.argv[1]}/2026-12-27-10{n:02}-rdc-teste-{i}.md', 'w').write(f'---\ntitle: "{t}"\nexcerpt: ""\n---\n## Teste\n\n### {t}\n`TESTE`\n\n- **O Fato:** {f}\n- **Fonte Original (27/12/2026):** [Ler matéria completa]({u})\n\n---\n')
