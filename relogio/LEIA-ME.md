# Relógio do Radar

Aciona as rotinas do Radar na hora certa sem depender do Claude nem do agendador do GitHub.

1. O cron do painel da Hostinger chama o `acionar.sh` a cada 10 minutos.
2. Nos horários de Brasília listados nele, o script aciona o `relogio.yml` do `radar-scheduler`, que decide o que está pendente e evita disparo em dobro.
3. Se o GitHub não responder, o script tenta de novo na chamada seguinte, por até 2 horas.

- **Instalar ou mudar horários:** editar `instalar-relogio.sh` e entregar pelo `entregar.yml`, no modo `instalar`. Os horários precisam vir depois da abertura do período no `relogio.py`.
- **Chave:** secret `RADAR_RELOGIO_TOKEN` do `radar-scheduler`, com permissão só de Actions naquele repositório. O modo `chave-relogio` do `entregar.yml` leva a chave ao servidor e testa. Trocou a chave: rodar esse modo de novo.
- **Registro:** `radar-relogio/registro.txt` no servidor, fora da área pública.
