#!/bin/bash
# Instala no servidor o relógio do Radar, fora da área pública. Quem chama é o cron do painel, a cada 10 minutos.
# Sem a chave (radar-relogio/chave), o relógio só registra que foi chamado e não aciona nada.
set -u
D="${PASTA:-$HOME/radar-relogio}"; umask 077
parar() { echo "PAROU: $1 Nada foi alterado."; exit 1; }
mkdir -p "$D" || parar "não consegui criar a pasta."
cat > "$D/novo.sh" <<'FIM' || parar "não consegui gravar o relógio."
#!/bin/bash
# Relógio do Radar: aciona o relogio.yml do GitHub nos horários abaixo, de Brasília. Lá é decidido o que está pendente.
# Uso: acionar.sh (cron) | acionar.sh conferir (testa a chave sem acionar nada)
set -u
D="$(cd "$(dirname "$0")" && pwd)"; umask 077
# 07:30, 20:40 e 22:10 são a segunda chance: se a rotina já rodou, o GitHub não faz nada
HORARIOS="${HORARIOS:-07:00 07:30 16:40 20:05 20:40 21:40 22:10}"
VALE=120 # minutos em que um horário perdido ainda é acionado
API="${API:-https://api.github.com}/repos/cadubarbosabr/radar-scheduler/actions/workflows/relogio.yml"
export TZ='<-03>3' # Brasília, sem depender do fuso do servidor
AGORA="${AGORA:-$(date '+%F %H:%M')}"
registra() { echo "$AGORA $1" >> "$D/registro.txt"; tail -n 300 "$D/registro.txt" > "$D/registro.tmp" && mv "$D/registro.tmp" "$D/registro.txt"; echo "$1"; }
# A chave vai pela entrada do curl, para não aparecer na lista de processos
github() { printf 'header = "Authorization: Bearer %s"\n' "$(tr -d '[:space:]' < "$D/chave")" | curl -sS -K - -m 40 -o /dev/null -w '%{http_code}' -H 'Accept: application/vnd.github+json' "$@" 2>/dev/null; }

if [ "${1:-}" = conferir ]; then
  echo "última chamada do cron: $(cat "$D/batida" 2>/dev/null || echo nenhuma)"
  tail -n 8 "$D/registro.txt" 2>/dev/null
  [ -s "$D/chave" ] || { echo "FALTA a chave."; exit 1; }
  C=$(github "$API"); [ "$C" = 200 ] && { echo "CHAVE ACEITA pelo GitHub."; exit 0; }
  echo "CHAVE RECUSADA pelo GitHub (código $C)."; exit 1
fi

echo "$AGORA" > "$D/batida"
min() { echo $(( 10#${1%:*} * 60 + 10#${1#*:} )); }
DIA="${AGORA% *}"; M=$(min "${AGORA#* }"); VEZ=""
for h in $HORARIOS; do n=$(min "$h"); [ "$n" -le "$M" ] && [ $(( M - n )) -lt "$VALE" ] && VEZ="$DIA $h"; done
[ -n "$VEZ" ] && [ "$VEZ" != "$(cat "$D/feito" 2>/dev/null)" ] || exit 0
[ -s "$D/chave" ] || { registra "FALTA a chave: horário das ${VEZ#* } não acionado."; exit 1; }
C=$(github -X POST "$API/dispatches" -d '{"ref":"main","inputs":{"modo":"valendo"}}')
case "$C" in
  200|204) echo "$VEZ" > "$D/feito"; registra "ACIONADO: horário das ${VEZ#* }." ;;
  *) registra "FALHOU (código $C): horário das ${VEZ#* }. Tenta de novo na próxima chamada."; exit 1 ;;
esac
FIM
bash -n "$D/novo.sh" || { rm -f "$D/novo.sh"; parar "o relógio chegou incompleto."; }
[ -f "$D/acionar.sh" ] && cp -p "$D/acionar.sh" "$D/acionar.anterior.sh"
mv "$D/novo.sh" "$D/acionar.sh" && chmod 700 "$D" "$D/acionar.sh" || parar "não consegui ativar o relógio."
case "$(readlink -f "$D")" in *public_html*) parar "a pasta ficou na área pública." ;; esac
echo "Linha do cron: */10 * * * * /bin/bash $D/acionar.sh"
[ -s "$D/chave" ] && echo "Chave: já instalada." || echo "Chave: ainda falta."
echo "PRONTO: relógio instalado."
exit 0
