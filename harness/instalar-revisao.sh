#!/bin/bash
# Leva ao Radar uma revisão aprovada. Faz backup, confere o site e desfaz tudo se algo falhar.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
[ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/revisao.json" ] || parar "o arquivo chegou incompleto."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-revisao"; mkdir -p "$BK/posts" || parar "o backup falhou."
indice() {
  [ -f "$SITE/scripts/radar-index.php" ] || return 0
  php -r 'require $argv[1] . "/scripts/radar-index.php"; radar_build_posts_index($argv[1]);' "$SITE" >/dev/null 2>"$T/indice" && ! grep -qE 'Fatal|Parse' "$T/indice"
}
desfazer() {
  for f in "$BK"/posts/*.md; do [ -f "$f" ] && cp -p "$f" "$SITE/posts/"; done
  indice; echo "PAROU: $1 O site voltou ao que era."; exit 1
}
N=$(php "$T/aplicar.php" "$SITE/posts" "$T/revisao.json" "$BK/posts") || desfazer "não consegui gravar a revisão."
indice || desfazer "o índice de notícias não pôde ser refeito."
sleep "${ESPERA:-2}"
for i in $(php -r 'foreach (json_decode(file_get_contents($argv[1]), true) as $r) echo $r["id"], "\n";' "$T/revisao.json"); do
  c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/noticia/x-$i?r=$RANDOM"); [ "$c" = 200 ] || desfazer "a notícia $i respondeu $c."
done
c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM"); [ "$c" = 200 ] || desfazer "a página inicial respondeu $c."
echo "Backup: $BK"
echo "PRONTO: $N notícias revisadas."
exit 0
#PACOTE
H4sIAAAAAAAAA+1ZXZMTxxX1M7+iLa8taSOEJFjWXoKpDRh7yxgIi12uANlqzbSkhpnuoXtGy2KT
ymt+BnFVXHaVn6i85FX/JL8k53TP6GNZ7KQqTlWqmIKVNOq+9/a5955770gWmU6k6xez4p1f6xrg
unzpUnjFdfr14uWdy+8Mdy4OL40u7Qx3sW443B0N3hGDX82itavypXRCvOOsLX9u3S99/396/fYa
PH/uwgXxqZNzKYwVXpdKVLkUTs21X3xnxePFSyELZ+cylaJQmRVzmelUptb1xZfe7gnIwIplJIm7
+4f394/u3jm8fyjuffLVweH+nf5jb039xe/2r3/+5V1qPVy8Erl6poTKRbn4qawy24NiX+V4ncjS
CiVat6HVLV6WEN/qi+syL2jBc22FWbPyqjB8oTTXP/dg66gntgoJ7+I10/F1/OQR1m1JN51fObeF
rfhEu45SldhUdTq+dNpMuxOdqaOpKo8Sa0plSt+JIro9UbpKda+c0xPReVf7I+mcPOlQVLcrvhGT
Ywf4Oof3b3xy715PtO411mkzX7wkaA9Nq3tFqGe67Izw5kVjRhAEfVmVmyCvJ0yVZT3R1mkbCrcM
Fg3wKpMZ/ODjp4l1CjdEZ5rZcSeeV/RF+8JosN3PsVFc2xMPHgms35rAwHMC15YjCFDxwFdjnLiT
pzudsfTKyFx1sA7HHPTEh91H4tq1YMWVsC+cect1BVHRplLxdmPRb35Tf/YBYwDHNz8D6aRbb8i0
mUmshfFwsphUJik1oqXeS1t7onlv7Nx2ReWV6Hyw5bt7gLasD7bUXjg1PXKqyGSijhKZZWOZPOnU
YqIO0wmIi60cImrZVz/GxwfDR0AwqMFrBzdGAYd2G7Bs+Z4Y4uVpl7e2/JWlXqfKysFkWNPdehrv
v1jhtuUetEvN+G4/Eu9evUpx61YHCDrtC3/sYFWm9kSr29/utB767e7WhbwNlWsCulfO2vjee+8J
bHrj8hcbxjC5fskU9SxRrihfNyYfHwGyTJk1UYjUL+/fPP8hhH0sRoOBuCYcYM07XBzjbH0xAmz4
0e5qU5dh+88//60t9sRq3dknPS8ebj/cviNuYs0e326e+/Wtp2OCUqKQ64zGZ42Y/vZDE8S027Wv
Gz8LkJUNgc/VAtGtpxZOL1SpnZb4LrAVo+YMsAvHoJNLvMUHH7x+ns61vQPj9XRWfrvGeN31A1b1
CZfyuuIqBA66/14CLE99k+cQd5yeaiOzcOJfyIv2ebG9vWbW3va2aDNPNk7XFy3wG2/nDwaPTkF4
GhcfbI9EcZpTAtUktgC1TgJvB1Kjwg2eEt9+KwKxFNUGsUTNt+5c//zok6+7AfQmXv2ZPH1TZmAg
FKGtyRpBDwNBB1AN2e1FoP0lA1NsYitTvpn/95OZ0kuGFCmqGc6wtomQIWpQ+xIt/Wu6VTKzUN4L
uF4599+v/6F8Shuq839ferx+vv8bjnaGw1P93wg33/Z//4vrwblvWjpt7bUu7e7s7AzSYavXinUD
925YY0PQaslijjdZ9QwdIhsamaE+JmjVEkUuwXeylE8rLEv0WDmz+AGcYD3EkRgh7DMwkHIebd6P
uci1Q/u4KRccpKaVwW0rboKXDDIiE/d1rpDLic1Z6JWbKLf4kV+x+TNyrqZy8T0NUuyxZLAthdUe
/ZrKY86NrUttX3ySo68VifRQBV70XjqZszVKFn/NlYtraYOTZvE96ECQT8Iikr57WmknUrC20s6G
jtXZRAomts7lVBkfdNgK93tUhZ55it1S5OiXE209dhl8WcXGFdqeVpIHrihLF1VGMhRy7HTFe6EV
95UvlEZtKWBJOIA189B9i7lyvPHYohRB2KQq1dhmfWBeUzJg/30FQ2WaawNAogCizgqRIPMhzTEB
gFiAJPo7Yac/W7yCZnwylO5VPpaAAK1JRTzOZzh7uXjptG24G+fiO2ezcCjKzisDMxoHAaisek6P
W/C4Syi3sDriLrWj5eCjVNG/vrX3oGUL+KVUqShndKMs255Sc1hrUpGxWLJAyQkig2tO2ik8FG19
olLIm1n7JO6H9wvB2g316fSEFUHJnNsDzuVMlmJmPbXBX8fSKeYC9FoDzS5FaCQV6P0E8MRwOVZO
iRnjOm096rVkpoAlMF/8hRjFMYZnvW9z2P0ZZFCq8HaMv6jOhH4Ku9LXAr7fetFrMnP40XgwuriT
rGfmQRPqCKSvbCon1sClGGEEgVDPCpwDqiUzYQzBwU/RtZlWoTWHV+8pjb9fGp3aVZ7urwTC64kN
wQgjRyNuT9VzgOtCyMaAiWOXrJAg+rkMfveqWiVgD0EO108UJpNc1YQy2umD+t9kTF/cxVHycBav
GeiQZX2ILhgJkWbxD7igPhHvLk/JtI3nRr4AUF0HtCthZl8cKjRdHmvuHtz26B2SkN5MHuvkOgNJ
6GS6znU4E7XXxvbFPvBA/iB7TJztsDkP0Z/z+Eseskgup6rNhLzenJkaoqEqk+ugzxkShN5MNFKz
OSIRIJQJohXcUMn65LYK4zqUQwnCakXIQEBlM8zn5Dpf28ls/DvUK1+GrETChsyk6GIT9kiS4LfX
ExNJlljwD5KlMnD+jN7HB5lwD9NMl4iBE8aARwaJG7ArR2FAHPUwHowuM+LUcUhbaRAQvRAQKMc2
Z5kIuSUnE5WUIY9TG8KkxCmSrEqjA3uQjDZa0ftPmMmZRUfL2w7u9/4YxM8StAQX5rH3aqDglNmr
JXJ7BI8u0AnQqBz6Nq8ogUFD7Tx3Zj1OOrPHgZXKGWikhGQkgBdTCXMaGDZIYS2jk92d5KK8lG7U
WqWKQ6WegKstnJrMdIHIleKzSh6jhQzkD7ZUJgVkdR5JcRtO0XI9ebHRMDKX8lQoSHIZsiznCBBw
Z11HkRoaiUDuqWMimMA0OGVFX9wRdvwYIw9q/+IHlrDqOWpiY1ktcGnXZuCfjqF1cOJAErKJD0n2
BF/NEyqBGZ9aO82UuK2OmbmRb0ihLKzl4gckPS2rnx/B93GsYaJIUcp8vPgBZCW+sNb4GXy4fxD7
CY5rucKhE8f6qlzoSTr1Olt211l4MvxokFweqnWf1XYlZB0UHIe+QProKhitWHNrax9XqSROSLKx
wztsKUo2B5N1791pTko/vERTUWQqZwtCX3h0XHJaoYiEUPQiR7IiFBtF16UbI88IE16CEUzppX62
AUv9csMCIaFJ5oE3qlJn5PHQX4WOy6iSlFfYDADrJERQ5VldljHVgDyXmk2PHiMoNGtDJFawE0pS
xhmn/I+DYpxZWE2DOpcGFzmULl4BXhbPalotfgSLW802hm5H7VjPsw/Ti4OPdjd62hXa90C75eIV
GxgIvy6LaQQy6o9VaxqpGsc42K/ZEeeLUc/6npWBwTVxqIuUtBE2OcWayK5eN80nYFBOE+mgdN+A
PWyBuZvIpAxI+r5K2aHWuhHODAGqYbw/0znc44iAW7wqaH1WJbEfhQJwZ0JBXufoJlMbaDD2ucAI
dIjh2bH5W3zPJlnlgfPIy6R6WI6uqAr92qaf9hscEsvGz4l53VI0ZoaAA8+MOUk78Rgsy0K9ipGm
4UzVBCg74ht6pMKC0ujOpmcKmMbYBSdXjCtEp1GPbUVeQDwZmJxiA5bFJADhE05vs2h70It2vVCx
YrKSoq1HpcS/oDg0lgFEG7qY1yvczwHXA84etX4dvyV0sbgWKln8xP6ihibAOyEvsXcnjQQ7oKTK
yWQRCS/HOi4IiKhMXQOzvenI6/fffHp76vwrl4RvTwFxbaNo3dDzKptKDkI1u4cgCJ5aZU9AmI5D
rIYmKl89DUM60YNpE9jr+Znu7l4a7F7eqIO3MEg8E7v9nUBK5CbDB+dexe4TslFpZvU0FOvT/hc3
xB+UEZdBfgcsbeK2nUtxSz5Ra5URPEGGD3zKnstNYmeaK2a1XZcd8id0rz0UdDSMORNzZVmO4dat
XMsWLqLHn0TUpkGyrCQJtQ6MZgNmtYr969LSHl0YrO+L+zWdhhCMAYguPAxpaA6ZWGLFN43Er0n7
N7TMkU/inix0yk4VZQKlh+Osj+U6nLWK1JyrnB4MD76G70PP6P0zhsfKh/gAYJsohHFj2QJok5Ke
0G7bGA35hooeoAhQgjkQvUmI8ViGIb2IE+L585l8foLJUqbn/UmOWfaMznPMR5LgnSwL7Vd0+BmH
j1B5dj9Z6Mm04QbYOh/2B4IJyrYn9IBx0GNHgf/Rc6lEDZhwFE9qSRdyRa9DdZqGlhSFMU6fYvin
0fs8qnUnAZGkFiozAD1TGYL0WJez+B231GsjUEX4sYMDLYcTExa4ypwvUSgC7qygBg0p7UD6YzB9
U2N5cbCr5M5gPaG+OClnOMP+AWNmmTVQh8R8NdVJnUqNIy3cFGZHqDPKTWM/d7C/3qV8JU1oRHpR
FL5fU0JhaCtA6qsWhU94yOWcdvm73nMu45Ai66GOS/jkgLLquibXwhN6FFgIQI8GfFKSzUIypTV9
NbkFHmwGOL4/lmW5GumWtMdeEfmKNtaGYQsrHK3AELD4KdbggjWaD3n4A4big4IwtA5Gu734GKNe
gHcIOT5X8fGpGHnfhUe9AQd8KAOdTHSgQGnsGQkWKTgEXJjdXGzagm0BHVe3qw3uIv641shtLKsf
JmEtilR8stVYh/6DxST0TjguBEenW7aljZcAiqmn6+9sU9AxlS9eIiXPyESkoEVHzixcWhYCouQv
I/xZku66f+fuIYGo3cHVHFWlQfhnUufhEWGoi89V+BaBo6dG2MlKakxdnNb5ksd0BAkLeO6QONDI
57hl7M5CBnnWD86MSoZHQwjnlHv49gT3OBYu5fN5EodCcAATLZdhjLqCIVYk0rRLYn3r1hdscDS7
klMJeO7Rr/Bo/u319np7vb3eXm+vX+36F11BL9UAKAAA
