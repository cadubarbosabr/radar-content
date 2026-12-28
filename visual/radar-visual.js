/* RADAR: novo visual dos cards e da leitura.
   Incluir no fim do default.php, depois do <script> da página:
   <link rel="stylesheet" href="/visual/radar-visual.css"><script src="/visual/radar-visual.js"></script>
   Usa o que a página já tem: openPost, closeModal, applyClientSearch, postCache e /post-api.php. */
(() => {
  const grid = document.getElementById('posts-grid');
  if (!grid || typeof openPost !== 'function' || typeof postCache === 'undefined') return;

  const CHAMADA = 'Na prática';
  // Textos repetidos em todas as notícias: quando o Insight é um destes, o bloco não aparece.
  const GENERICOS = [
    'Sinais como este reforçam a urgência de monitoramento contínuo',
    'Movimentos estruturais na camada de infraestrutura e plataformas definem',
    'A evolução acelerada de modelos e agentes exige que lideranças avaliem',
    'Identidade é o novo perímetro: proteger credenciais'
  ];
  const FRASE = 'Sinais rápidos, curadoria contínua e visão estratégica em IA, Cyber e Tecnologia.';
  const LARGURA_MINIMA = 400; // imagens menores ficam borradas quando ampliadas

  // Com data-noticia na tag, os endereços são /noticia/titulo-1a2b3c4d (exige o materia.php e o .htaccess).
  const LEGIVEL = 'noticia' in document.currentScript.dataset;

  const $ = id => document.getElementById(id);
  const el = (tag, cls, txt) => { const e = document.createElement(tag); if (cls) e.className = cls; if (txt) e.textContent = txt; return e; };
  const guarda = {
    get(k) { try { return localStorage.getItem('radar-' + k); } catch { return null; } },
    set(k, v) { try { localStorage.setItem('radar-' + k, v); } catch {} }
  };
  const limpo = s => (s || '').replace(/\s+/g, ' ').trim();
  const chave = s => limpo(s).toLowerCase().replace(/[^\p{L}\p{N}]+/gu, '');

  /* ---------- Conteúdo ---------- */

  // Separa Fato, Contexto, Insight e Fonte. Devolve null nas edições com várias notícias.
  function partes(data) {
    if (data.rv !== undefined) return data.rv;
    const doc = new DOMParser().parseFromString(data.html_content || '', 'text/html');
    const p = {};
    if (doc.querySelectorAll('h3').length === 1) {
      doc.querySelectorAll('li').forEach(li => {
        const rot = li.querySelector('strong');
        if (!rot) return;
        const nome = rot.textContent.toLowerCase();
        const a = li.querySelector('a');
        rot.remove();
        const txt = limpo(li.textContent);
        if (/^o? ?fato/.test(nome)) p.fato = txt;
        else if (nome.startsWith('contexto')) p.contexto = txt;
        else if (/insight|na prática/.test(nome)) p.pratica = txt;
        else if (nome.startsWith('fonte') && a && /^https?:\/\//i.test(a.getAttribute('href') || '')) {
          p.url = a.getAttribute('href');
          p.fonte = limpo(a.textContent).replace(/^Ler matéria completa em\s*/i, '');
        }
      });
    }
    if (!p.fato) return data.rv = null;
    if (p.pratica && GENERICOS.some(g => p.pratica.startsWith(g))) p.pratica = '';
    p.titulo = tituloLimpo(data.title, p.fato);
    // Links do Google News: o veículo real está no fim do título.
    if (/^https:\/\/news\.google\.com\//.test(p.url || '') && limpo(data.title).match(/ - [^-]{3,60}$/)) p.fonte = limpo(data.title).split(' - ').pop();
    p.fato = fatoLimpo(p.fato, limpo(data.title));
    return data.rv = p;
  }

  // Tira do título a assinatura do agregador, "(Autor/Veículo)" ou " - Veículo", e encurta
  // só em pontos que não mudam o sentido. Mesma regra do materia.php.
  function tituloLimpo(t, fato) {
    t = limpo(t);
    const ass = t.match(/^(.{20,}?)\s*\(([^()]+)\)$/), vei = t.match(/^(.{20,}) - ([^-]{3,60})$/);
    if (ass && (ass[2].includes('/') || chave(fato).startsWith(chave(ass[2])))) t = ass[1];
    else if (vei && chave(fato) === chave(t)) t = vei[1];
    const corte = t.length > 90 && t.match(/^(.{40,}?)(?:;\s|,\s(?=(?:d[oae]s?|dizendo|incluindo|aparentemente)\s))/);
    return corte ? corte[1] : t;
  }

  function slug(t) {
    let s = t.toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '').replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');
    if (s.length > 70) s = s.slice(0, 71).replace(/-[^-]*$/, '');
    return s || 'noticia';
  }
  const titulos = {};
  const endereco = id => LEGIVEL ? '/noticia/' + slug(titulos[id] || '') + '-' + id.slice(0, 8) : '?id=' + encodeURIComponent(id);

  // "Autor / Veículo: título repetido — texto": fica só o texto. Fato igual ao título some.
  function fatoLimpo(f, titulo) {
    const i = f.indexOf(' — ');
    if (i > 0 && f.length - i > 60 && chave(f.slice(0, i)).includes(chave(titulo).slice(0, 25))) f = f.slice(i + 3);
    return chave(f).startsWith(chave(titulo)) && f.length < titulo.length + 60 ? '' : f;
  }

  // Ilustração genérica: imagem com data diferente da data da notícia.
  const MES = { jan: 1, fev: 2, feb: 2, mar: 3, abr: 4, apr: 4, mai: 5, may: 5, jun: 6, jul: 7, ago: 8, aug: 8, set: 9, sep: 9, out: 10, oct: 10, nov: 11, dez: 12, dec: 12 };
  function generica(src, data) {
    const a = (src || '').match(/(\d{4})-(\d\d)-\d\d-/), b = (data || '').toLowerCase().match(/\d{1,2} ([a-z]{3})\w* (\d{4})/);
    return !!(a && b && MES[b[1]] && Math.abs((a[1] - b[2]) * 12 + (a[2] - MES[b[1]])) > 1);
  }

  const praticaEl = txt => {
    const d = el('div', 'rv-why');
    d.append(el('b', '', CHAMADA), el('p', '', txt));
    return d;
  };

  /* ---------- Cards ---------- */

  function montaCard(card) {
    const id = card.dataset.id, h2 = card.querySelector('h2'), titulo = limpo(h2 && h2.textContent);
    const quando = [...card.querySelectorAll('span')].map(s => limpo(s.textContent)).find(s => /\d{4}$/.test(s) && s.length < 40) || '';
    const resumo = limpo((card.querySelector('p') || {}).textContent);
    const img = card.querySelector('img');

    const t = el('div', 'rv-t'), meta = el('div', 'rv-meta');
    meta.append(el('b', '', card.dataset.category));
    if (quando) meta.append(el('span', '', quando));
    titulos[id] = tituloLimpo(titulo, resumo);
    const h = el('h2'), a = el('a', '', titulos[id]);
    a.href = endereco(id);
    a.addEventListener('click', ev => {
      ev.stopPropagation();
      if (ev.metaKey || ev.ctrlKey || ev.shiftKey || ev.altKey) return;
      ev.preventDefault();
      openPost(id, { pushHistory: true });
    });
    h.append(a);
    t.append(meta, h, el('p', 'rv-fato', resumo));

    const semImagem = () => { const i = card.querySelector(':scope>img'); if (i) i.remove(); card.classList.add('rv-sem'); };
    if (img && !generica(img.getAttribute('src'), quando)) {
      const novo = el('img');
      novo.alt = '';
      novo.loading = 'lazy';
      novo.addEventListener('load', () => { if (novo.naturalWidth < LARGURA_MINIMA) semImagem(); });
      novo.addEventListener('error', semImagem);
      novo.src = img.getAttribute('src');
      card.replaceChildren(novo, t);
    } else {
      card.replaceChildren(t);
      semImagem();
    }
  }

  function completaCard(card, data) {
    const p = partes(data);
    if (!p) return;
    const t = card.querySelector('.rv-t'), fato = t.querySelector('.rv-fato');
    const a = t.querySelector('h2 a');
    titulos[data.id] = a.textContent = p.titulo;
    a.href = endereco(data.id);
    fato.textContent = p.fato;
    fato.hidden = !p.fato;
    if (p.pratica) fato.after(praticaEl(p.pratica));
    if (p.url) {
      t.querySelector('.rv-meta b').after(el('span', '', p.fonte));
      const s = el('a', 'rv-src', 'Abrir no ' + p.fonte + ' ↗');
      s.href = p.url; s.target = '_blank'; s.rel = 'noopener noreferrer';
      s.addEventListener('click', ev => ev.stopPropagation());
      t.append(s);
    }
  }

  // Busca o texto completo só dos cards que estão perto da tela, três por vez.
  const fila = [];
  let ativos = 0;
  function busca() {
    while (ativos < 3 && fila.length) {
      const card = fila.shift(), id = card.dataset.id;
      ativos++;
      (postCache[id] ? Promise.resolve(postCache[id])
        : fetch('/post-api.php?id=' + encodeURIComponent(id)).then(r => r.ok ? r.json() : Promise.reject()))
        .then(d => { postCache[id] = postCache[id] || d; completaCard(card, postCache[id]); })
        .catch(() => {})
        .finally(() => { ativos--; busca(); });
    }
  }
  const cards = [...grid.querySelectorAll('.post-card')];
  const perto = new IntersectionObserver(es => {
    es.forEach(e => { if (e.isIntersecting) { perto.unobserve(e.target); fila.push(e.target); } });
    busca();
  }, { rootMargin: '500px' });

  /* ---------- Topo e modos ---------- */

  function montaTopo() {
    const logo = document.querySelector('header .cursor-pointer'), form = $('radar-search-form');
    if (!logo || !form) return;
    const topo = logo.parentElement, nav = topo.querySelector('nav'), intro = form.parentElement;
    topo.classList.add('rv-top');
    const vista = el('div', 'rv-vista');
    vista.setAttribute('role', 'group');
    vista.setAttribute('aria-label', 'Modo de exibição');
    ['cards', 'lista'].forEach(m => {
      const b = el('button', '', m === 'cards' ? 'Cards' : 'Lista');
      b.type = 'button'; b.dataset.modo = m;
      b.addEventListener('click', () => { guarda.set('modo', m); modo(m); });
      vista.append(b);
    });
    topo.insertBefore(form, nav);
    topo.insertBefore(vista, nav);
    const cat = new URLSearchParams(location.search).get('cat') || 'all';
    nav.querySelectorAll('a').forEach(a => { if (a.dataset.filter === cat) a.setAttribute('aria-current', 'page'); });
    const atual = nav.querySelector('[aria-current]');
    if (atual) nav.scrollLeft = atual.offsetLeft - nav.offsetLeft - 40;
    $('radar-search-input').placeholder = 'Buscar no Radar';
    const status = $('filter-status');
    if (status) grid.before(status);
    intro.className = 'rv-sr';
  }
  function modo(m) {
    grid.classList.toggle('rv-lista', m === 'lista');
    document.querySelectorAll('.rv-vista button').forEach(b => b.setAttribute('aria-pressed', b.dataset.modo === m));
  }

  /* ---------- Leitura ---------- */

  let lead, conta, voltar = null, fs = Math.min(24, Math.max(16, +guarda.get('fs') || 18));

  const REDES = [['em', 'E-mail'], ['wa', 'WhatsApp'], ['li', 'LinkedIn'], ['fb', 'Facebook'], ['tw', 'X']];

  function compartilha(titulo) {
    const t = encodeURIComponent(titulo), u = encodeURIComponent(location.href);
    $('btn-em').href = 'mailto:?subject=' + t + '&body=' + t + '%0A%0A' + u;
    $('btn-wa').href = 'https://wa.me/?text=' + t + '%20' + u;
    $('btn-li').href = 'https://www.linkedin.com/sharing/share-offsite/?url=' + u;
    $('btn-fb').href = 'https://www.facebook.com/sharer/sharer.php?u=' + u;
    $('btn-tw').href = 'https://twitter.com/intent/tweet?text=' + t + '&url=' + u;
  }

  function montaPainel() {
    const painel = $('modal-panel'), corpo = $('view-body'), caixa = corpo.parentElement, img = $('area-img-container');
    caixa.className = 'rv-ler';
    const barra = el('div', 'rv-bar');
    conta = el('span');
    const bt = (txt, rot, fn) => { const b = el('button', '', txt); b.type = 'button'; b.setAttribute('aria-label', rot); b.addEventListener('click', fn); return b; };
    const tam = d => () => { fs = Math.min(24, Math.max(16, fs + d)); guarda.set('fs', fs); painel.style.setProperty('--rv-fs', fs + 'px'); };
    barra.append(conta, bt('A−', 'Diminuir texto', tam(-2)), bt('A+', 'Aumentar texto', tam(2)), bt('✕', 'Fechar leitura', () => closeModal()));
    painel.prepend(barra);
    painel.tabIndex = -1;
    painel.style.setProperty('--rv-fs', fs + 'px');

    const meta = el('div', 'rv-meta'), cat = el('b');
    const troca = (velho, novo) => { novo.id = velho.id; velho.remove(); return novo; };
    meta.append(troca($('view-category'), cat), troca($('view-author'), el('span')), troca($('view-date'), el('span')));
    lead = el('p', 'rv-lead');
    // Compartilhar: sai do fim da página e vai para logo abaixo do título.
    const redes = el('div', 'redes'), antiga = $('btn-em').parentElement.parentElement;
    redes.append(el('span', '', 'Compartilhar'));
    REDES.forEach(([id, nome]) => {
      const a = $('btn-' + id);
      a.className = id; a.title = nome;
      a.setAttribute('aria-label', (id === 'em' ? 'Enviar por ' : 'Compartilhar no ') + nome);
      a.innerHTML = '<svg aria-hidden="true"><use href="/visual/redes.svg?v=1#' + id + '"/></svg>';
      redes.append(a);
    });
    antiga.remove();
    caixa.prepend(meta, $('view-title'), redes, lead, img);

    const foto = $('view-img');
    foto.addEventListener('load', () => { if (foto.naturalWidth < LARGURA_MINIMA) img.style.display = 'none'; });
    foto.addEventListener('error', () => { img.style.display = 'none'; });
  }

  function montaLeitura(data) {
    const corpo = $('view-body'), p = partes(data);
    corpo.classList.toggle('rv-nova', !!p);
    compartilha(p ? p.titulo : limpo(data.title));
    lead.textContent = p ? p.fato : '';
    lead.hidden = !lead.textContent;
    if (generica(data.image, data.date_pt || data.date)) $('area-img-container').style.display = 'none';
    $('related-list').querySelectorAll('span:last-child').forEach(s => { s.textContent = tituloLimpo(s.textContent, ''); });
    if (!p) {
      corpo.querySelectorAll('blockquote').forEach(q => { if (q.textContent.includes(FRASE)) q.remove(); });
      return;
    }
    $('view-title').textContent = p.titulo;
    if (p.fonte) $('view-author').textContent = p.fonte;
    const blocos = [];
    if (p.pratica) blocos.push(praticaEl(p.pratica));
    if (p.contexto) {
      const c = el('div');
      c.append(el('h3', 'rv-sub', 'Contexto'), el('p', '', p.contexto));
      blocos.push(c);
    }
    if (p.url) {
      const a = el('a', 'rv-cta');
      a.href = p.url; a.target = '_blank'; a.rel = 'noopener noreferrer';
      a.append(el('span', '', 'Ler a matéria completa no ' + p.fonte), el('span', '', '↗'));
      blocos.push(a);
    }
    corpo.replaceChildren(...blocos);
  }

  const fundo = v => document.querySelectorAll('body>header,body>main,body>footer').forEach(e => { e.inert = v; });

  const abrirOriginal = openPost, fecharOriginal = closeModal, buscarOriginal = applyClientSearch;
  window.openPost = async function (id, op) {
    const pronto = abrirOriginal(id, op);
    if (!postCache[id]) { lead.hidden = true; $('view-body').classList.remove('rv-nova'); $('area-img-container').style.display = 'none'; }
    const ids = getVisiblePostIds(), i = ids.indexOf(id);
    conta.textContent = i < 0 ? '' : (i + 1) + ' de ' + ids.length;
    voltar = id;
    fundo(true);
    $('modal-panel').focus({ preventScroll: true });
    await pronto;
    if (currentPostId === id && postCache[id]) montaLeitura(postCache[id]);
  };
  window.closeModal = function (op) {
    fecharOriginal(op);
    if (currentPostId !== null) return;
    fundo(false);
    const a = voltar && grid.querySelector('[data-id="' + CSS.escape(voltar) + '"] h2 a');
    voltar = null;
    if (a) a.focus({ preventScroll: true });
  };
  if (LEGIVEL) {
    // Os caminhos da página são relativos; a base mantém tudo certo quando o endereço muda.
    if (!document.querySelector('base')) { const b = el('base'); b.href = '/'; document.head.prepend(b); }
    const lista = location.pathname.startsWith('/noticia/') ? '/' : location.pathname + location.search;
    window.buildPostUrl = id => {
      if (!id) return location.origin + lista;
      if (postCache[id]) titulos[id] = (partes(postCache[id]) || {}).titulo || limpo(postCache[id].title);
      return location.origin + endereco(id);
    };
    const fecharPainel = window.closeModal;
    window.closeModal = op => {
      if (!(op && op.syncHistory === false) && location.pathname.startsWith('/noticia/')) {
        if (openedViaPush) { openedViaPush = false; history.back(); return; }
        history.replaceState({}, '', lista);
      }
      fecharPainel(op);
    };
    addEventListener('popstate', ev => {
      if (location.pathname.startsWith('/noticia/') && ev.state && ev.state.postId) { openedViaPush = true; openPost(ev.state.postId, { pushHistory: false }); }
    });
  }
  window.applyClientSearch = function (q) {
    buscarOriginal(q);
    if (cards[0]) cards[0].classList.toggle('rv-hero', !limpo(q));
  };

  /* ---------- Início ---------- */

  document.documentElement.classList.add('rv');
  montaTopo();
  montaPainel();
  cards.forEach(montaCard);
  if (cards[0]) cards[0].classList.add('rv-hero');
  modo(guarda.get('modo') === 'lista' ? 'lista' : 'cards');
  cards.forEach(c => perto.observe(c));
  const rodape = document.querySelector('body>footer');
  if (rodape) rodape.append(el('p', 'rv-frase', FRASE));
})();
