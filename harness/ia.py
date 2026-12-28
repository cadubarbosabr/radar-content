"""Conversa com o modelo de linha de comando e lê páginas. O modelo só recebe texto e devolve JSON."""
import html, json, os, re, shlex, subprocess, sys, tempfile
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'revisor'))
import validar as regras

LIMITE = 118_000  # um argumento no Linux tem no máximo 128 KB
FALHAS = (RuntimeError, ValueError, TypeError, KeyError, AttributeError, subprocess.TimeoutExpired)

def pergunta(texto):
    """Devolve a lista ou o objeto JSON da resposta."""
    if len(texto.encode()) > 126_000: raise ValueError('pergunta longa demais')
    cmd = shlex.split(os.environ.get('IA_CMD', 'copilot -s --no-color'))
    with tempfile.TemporaryDirectory() as vazio:  # o modelo começa em uma pasta sem nada
        r = subprocess.run(cmd + ['-p', texto], cwd=vazio, capture_output=True, text=True, timeout=600)
    if r.returncode != 0: raise RuntimeError(f'o modelo falhou ({r.returncode}): {(r.stderr or r.stdout)[-400:]}')
    m = re.search(r'[\[{].*[\]}]', r.stdout, re.S)
    if not m: raise ValueError('a resposta não trouxe JSON')
    return json.loads(m[0])

def limpa(v):
    """Texto em uma linha, em qualquer nível do JSON."""
    if isinstance(v, str): return re.sub(r'\s+', ' ', v).strip()
    if isinstance(v, list): return [limpa(x) for x in v]
    if isinstance(v, dict): return {k: limpa(x) for k, x in v.items()}
    return v

def pagina(u):
    """(código, texto principal) de uma página."""
    cod, b = regras.baixa(u)
    for tag in ('article', 'main'):
        m = re.search(rf'<{tag}\b.*</{tag}>', b, re.S)
        if m and len(regras.texto(m[0])) > 1200: return cod, regras.texto(m[0])
    return cod, regras.texto(b)

def sem_copia(ev, base):
    """Verdadeiro se o trecho não está na base. Compara só letras e números: aspas e espaços variam na cópia."""
    so = lambda t: re.sub(r'[^\w]+|_', '', regras.raso(t))
    return len(ev) < 25 or so(ev) not in so(base)

def numeros_soltos(novo, base):
    """Números do texto novo que não aparecem na base."""
    return sorted(regras.numeros(novo) - regras.numeros(base))
