// Posts do X pelo widget oficial (posts avulsos: a linha do tempo de perfil está quebrada no X).
// O script do X só entra na página quando um post está perto da tela ou é aberto.
(() => {
  let lib;
  const carrega = () => lib = lib || new Promise((ok, erro) => {
    const s = document.createElement('script');
    s.src = 'https://platform.twitter.com/widgets.js';
    s.onload = () => window.twttr && twttr.ready ? twttr.ready(ok) : erro();
    s.onerror = erro;
    document.head.append(s);
  }).catch(e => { lib = null; throw e; });

  // Se o widget falhar, continua valendo o link que já está na caixa.
  function monta(c, cards) {
    if (c.dataset.feito) return;
    c.dataset.feito = 1;
    carrega()
      .then(t => t.widgets.createTweet(c.dataset.post, c, { theme: 'dark', lang: 'pt', dnt: true, conversation: 'none', cards }))
      .then(e => { if (!e) throw 0; c.querySelector('a').remove(); })
      .catch(() => { delete c.dataset.feito; });
  }
  document.querySelectorAll('details.post').forEach(d => d.addEventListener('toggle', () => {
    if (d.open) monta(d.querySelector('[data-post]'), 'visible');
  }));
  const perto = new IntersectionObserver(es => es.forEach(e => {
    if (e.isIntersecting) { perto.unobserve(e.target); monta(e.target, 'hidden'); }
  }), { rootMargin: '200px' });
  document.querySelectorAll('.cx').forEach(c => perto.observe(c));
})();
