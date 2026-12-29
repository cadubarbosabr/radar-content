#!/bin/bash
# Rascunho em espera deixa de barrar a mesma notícia vinda de outro site.
# Confere a versão do coletor, roda a prova, simula uma coleta, faz backup e só então troca o arquivo.
set -u
SITE="${SITE:-$HOME/domains/radar.cadubarbosa.com.br/public_html}"
URL="${URL:-https://radar.cadubarbosa.com.br}"
CRON="$SITE/scripts/radar-cron.php"; NOVO="$SITE/scripts/radar-cron-novo-$$.php"; VISTAS="$SITE/history/radar-seen.json"
ANTES=835b6de60dad28165077f43c1e416f5c3dcccacb61411f9f538eb361bbe4ac21
DEPOIS=d7566c801c361a1f74fef60fd2b6e24cee8cd5153aa9990bbbadd0091b685e03
EU="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
T="$(mktemp -d)"; trap 'rm -rf "$T" "$NOVO"' EXIT
parar() { echo "PAROU: $1 Nada foi alterado no site."; exit 1; }
soma() { sha256sum "$1" | cut -d' ' -f1; }
[ -f "$CRON" ] && [ -d "$SITE/posts" ] || parar "não achei o Radar em $SITE."
[ "$(soma "$CRON")" = "$DEPOIS" ] && { echo "PRONTO: a correção já estava instalada."; exit 0; }
[ "$(soma "$CRON")" = "$ANTES" ] || parar "o coletor no servidor não é a versão esperada."
sed '1,/^#PACOTE$/d' "$EU" | base64 -d 2>/dev/null | tar xzf - -C "$T" 2>/dev/null && [ -s "$T/casos.json" ] || parar "o arquivo chegou incompleto."
php "$T/corrigir-espera.php" "$CRON" "$NOVO" || parar "a correção não se aplica a este coletor."
[ "$(soma "$NOVO")" = "$DEPOIS" ] && php -l "$NOVO" >/dev/null || parar "a versão corrigida não é a que foi testada."
php "$T/rodar.php" "$NOVO" "$T/casos.json" || parar "a versão nova não passou na prova."
timeout 115 php "$NOVO" --dry-run --max=10 > "$T/saida" 2>&1 || { tail -5 "$T/saida"; parar "a simulação falhou."; }
grep -E 'PHP (Fatal|Parse|Warning)|Fatal error|Warning:' "$T/saida" && parar "a simulação mostrou erro."
grep -q 'Coleta paralela finalizada: [5-9][0-9] fontes OK' "$T/saida" || parar "poucas fontes responderam na simulação."
BK="$HOME/backup-radar-$(date +%Y%m%d-%H%M%S)-espera"
mkdir -p "$BK" && cp -p "$CRON" "$BK/" && { [ ! -f "$VISTAS" ] || cp -p "$VISTAS" "$BK/"; } || parar "o backup falhou."
chmod --reference="$CRON" "$NOVO" 2>/dev/null || chmod 644 "$NOVO"
mv -f "$NOVO" "$CRON" || parar "não consegui trocar o coletor."
c=$(curl -sL -m 25 -o /dev/null -w '%{http_code}' "$URL/?r=$RANDOM")
[ "$c" = 200 ] || { cp -p "$BK/radar-cron.php" "$CRON"; echo "PAROU: a página inicial respondeu $c. O coletor voltou ao que era."; exit 1; }
# Libera a notícia do SSD no Canaltech, barrada em 29/12 por um rascunho que não foi ao ar
[ ! -f "$VISTAS" ] || php -r '
  $j = json_decode(file_get_contents($argv[1]), true); $n = 0;
  if (!isset($j["seen"]) || !is_array($j["seen"])) exit("Aviso: lista de vistas fora do formato; não mexi nela.\n");
  foreach (["c2c28dff736c40115a9103db9940dc3328adccb9", "fd8f308b3620e6233ebfb5f190b4155daa078ea3"] as $h) if (($j["seen"][$h] ?? "") === "repetida") { unset($j["seen"][$h]); $n++; }
  $t = $argv[1] . ".novo";
  if ($n && file_put_contents($t, json_encode($j, JSON_PRETTY_PRINT | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES) . "\n")) rename($t, $argv[1]);
  echo "Notícia do SSD liberada: ", $n ? "sim" : "não estava barrada", "\n";' "$VISTAS"
echo "Backup: $BK"
echo "PRONTO: rascunho em espera não barra mais a versão de outro site."
exit 0
#PACOTE
H4sIAAAAAAAAA+1bW3PbxpL2s37FhMUEpEyRuviSI8Vx5FvsTXw5kuPdU6LCGgJDEjGAQWYASU7i
qvMzdqt2q9abh1RSlSfvvuSV/+T8kv26BwBBipK9WTtVZ1eoskhiZrp7erq/vgDu9i6992sd1/X1
df5cP/3J3zeubm1cuX5l/crWJu5fv76+eUlcff+iXbqU20waIS4ZrbPz5r1p/O/06vZ8abXtfmN1
8r540AFfu3LljPPf2Li2eWX+/Dc2rm9uXRLr70ug+vX//Py/XxGNzMgg96VubIuDFSEOGo+0ySbi
C22UTIRvXqSZFhPpP7eNjmjwFxEoDIQYGBs5CqVIsESt+bxEL5sXaxVIuzjvsMMMb0c6D0aRNErY
VKnAilTbbO3bXCZZHhcigFM6eUGka9OlryJl5Lww6fS1xeLpfyRZ6MvfsaIQa/eBIOvI8hSzZWxF
rAMVEb1dESahH8oo/E5Of5r+qGmjD3aFr+PUhLFyM7WbWtJYPqXgdU/aTJlqboYZtDpTccrEF/nF
Cqp8ixnlVtI0UmIUnigrvlNGrwXyhYBCjllEHsShmHCMSTKaSCIYQDE096wpJZ2Sx0OdTWgL8oUV
n6sY8tDKh9MfidR34ttcic+nv8RKW8jqK6j6SOenp/DK+oyC/NPjMLHCqlQamalAyEwMQxgqUSjp
utEA36QWibS+Mm8aLhWUZBOj09AXxzA6K2DyKUxF7D5wh4hxM32NcUlSGjGCBRshcaI8Xq1eHCzI
P1EGCjwJM2hdG3E3GYeJUiZMxrS8HA0k1E4iYi2mqGQiTSjrM7D+9HjlRTLH+tuwKzFUNhOpkT7s
WbE/DjXcLzXTV2ThcEwt/OnrIBxr4dYtn1OjWbJ5dBSSZaSRTFhNQwWThl9h1xonhu2zZbOhy4Qd
trZEfSNxDFhnEqgoj6WA/RplZeEPZHhMSIVGvvXaoHQnW3gZ6RFEKt1gNzBOnKZ4HgJefJ0wE2Iw
/Xe4SgDds/lhIpBBJtOfSAF0hEJhLmxRxktnFyKUjGeTC85ZOJ6QZ/uTMCW+mdERH0jxHSLHMrQC
jqWNtrQD/KPZ9VnqnFklI+zvGHrBLJiYD9PiLX+1e5foSDGGZcJyYBjTV3Ra2mCPRoDM3Thkr1gy
z81KYAn1eQXH44lKRG6VgdHkdiKGgHyiAX2EWP1LAjwiI8qzkGApcIB1atTm01cmrJAQ6ifziwAB
IwNUNLmf5Ybtk+8ouoU7fFLTX9lUzx88XBFEG5xTleHobBXpnsjprxa6vSXDE02mr6e/DlUsjlQS
sFVNX/t5xICVqQjQhw82i4cqY+t8asJhnkDYiYaBBtNfKiIzGn/76z+XZFJljpSBDNr+7a//UhLq
CD/MWMkmtD6mwcgQI46kXyDC9LdhVItLd22WB+QpmDxESCNL9CcyG+qsNEM5JHqJjMnkrIomZGbT
n4PQZxgc5zAiQfHVnWx5BjAw5efO0h2XbfH5k6edEpVVCQgBQuhS2i4KhTMm0Oafrn3I5rp1bZ3l
xGAY5xGZUgdmbStpiaauqNLSj7ewVJH5z4QFLofuIFhYM/O1XRehnNpjFU9fw5XJ6ZWFjuCVJZX9
L8T9F0l4UogLd8CpBbkLnPdvPbxy17mbrwIOf4vza7MhJLZg2ZTdSlrEt1Wo6SjpJCN3ksBE8NpH
LpED+QupN0QcRpMiiYDRKKOmPzkkU2sQIxLqhPIh3EqkOAphaVXOEXA0w4YfwfKj6c8k7LNzZxCx
6X/SQcG3Y5r3X4p5zYlBsFPznCAcKcM6r1znmX4hxb0wkeTHEcL3UR6Nl4vHSDmCoTMHJGHML1XW
aue6SyVGLiinv5ESYnEbaCbTnAIf09nozElbkioU+sW92+IfZEqDErke5lv2k/NlkxmUs3G9c+Wq
I12oxY+csbk04Azt/zmneHsnlGNktQAdW9DcXKS2IOnnWo8jOnSGeckIGmgkCEmBmhm7pfgyTPIT
5CDSR9RimQMCcZ+oCSpNSLqvEBBdZobVz5VJEITdQjD+WFDC7Zaxmx6h7qOTqBMpE4kH+7uQNHAJ
n3LbzQ2jH287h88yp1oyCZv/c5Gv35bZnWck0X1sh6IDTC7S5NxvtdJlOBSFTWGHxFQGhECWihVK
awvDVKgXkCeURvkw9Ck6jij34VxPBPA+RN9EUi7pKAcqPAHp/f071h361pUPi+g6fZUSNpMC/zEE
UBxbsbHB1UyWpXa717MhypdhV53IGPlYz9qAE9iKLad/BQOrcmJyinyN+inScpE0gn8N+L/aBebF
+gguUaY+yAGSMgUqEe/2Pz18SmYZQV+wBjU2DE9PcIDTV2Od6HO25J/EbE2PEe9r7BaJclz71yr5
iclW2bMLeRDf/m2e5yzKUeYWKD+07EZaZGUQpWNOVVQDJTkm4Ovga6rDwludJCMdEgyT9cqATT5M
pr/6IcdF2CnMXbT2VI7cy7br+z0+Pu5myp9AW6oLQO5tXtvY3Py4l26c0vd7NyeSZeHcdZ65xPc9
GtVQIsP7wzaZqGPbHTPSsb6NtT1UuaGPsN47+T+11fcAD/QPd6TZFnN7eS9YQPY4jLSOh8qM+bDo
8NwhvXNAeHunnNv4O42ZZxycdKveTVQ920YdOXfCR5KD2srLlT+y/9ftuZ5OaNZcKO2mk/Qd83hT
/3dr89pC/3fr6ubVi/7vH3F9chPnvdLriX11Aieu5XvUINKRyjSAx05fw/ozCq/sBtAYu6RwFTUv
6Io9af08cXWbMyYqhRQquigfYwlKIWCtLXJninNakEN0if9XFqUmZBFL7FHcffR0b/fOrtjffYC/
QrRkdesbuB4gB8mEFNRm0dQIguMVsrRXmlbcEC3kjSgh2qMwUoOxygaEHQAi22pKMz462Dhs76yE
I56HUqvVRGHqjfLEz0JgB1JOaQbHMsxAY/AiVFFgvbb44MYNQgar2uJ7AezSwMhSZyxXxjA502m3
nzR2BHXxWlvtHfFypcnZBuSrWBWCimagOqL8TmGpQy0I0TxS3yna0EabGi+i9VHTtrfFkQ4D8T3Q
UYhmglGbD7EWm8yTjPcCctggjdMmMYdkd8RI+NGxwTm09p/eubu3x10N3k4JsdDn983kpeD526Ih
ugWHFou53hF/Wm/jZgP7axcb3OQNskQkL4kDY4mAi25RsSmIv7PycqfQRKshVsWjwtBsYWmqOkxu
jBSWBQuCZJmMcYqwHKoRqLbgeoEaE7F2ppFz54QfPUgx0W4lG6+Zs94+g/3bsu+Kx9Vt9o5T7lB2
GpbZTtXrTmhi3Ue6rMFKG73V1X4CmXYRzi3i0IQaZxzVh+AOWw7BlLZpZZgLikTT36IsjPHlCrXv
cfJHYdGFcv6WapTD0U2i2uMtf/LJJ94jbwWcVsCotqsznJgbg7J05JtiH5uHISJpBytObmqeLbhc
xE7j4iB0DgIxZVXYxDZxlGOjxlTSYe6tMvMQyEGwKpTkP9glNfQ6glJ/5zCsN/lNHlD7u1sdWXFi
CZzJSd0Fh97KuX5cORxBw8zlojB5Dscaah2tfF85zlBalcDkWkFo+JNXtR0UeJWdABvcGrqMgvSJ
AwrngqVbkILIM5B7+mKUVJLkYFx8v/Epgdu4ch2v93ULqdIP8Q9IINr9bs8DTnksdqYjfaxMq4Q6
+JdVg9xErWbeEU/uPxl8tffl4P7j/adtCHzzJtY5cZgBzsSfgHx/tb96j7BRPCYURlHWXe0f9lst
zmBubvd7/d7B1+2+Pbzc7uNjtdmLwb9k+tkSgGUVwdPjAoGaSCmxb95/yynaDRSa4nFWqCc++mj2
s1gQA6yd+G0a/iBMBuR7L1o0sSMOvIVygzRUzyzp91yK6x12YFY5AeTLldIR3rnHsSWuPAITBLtn
cuwer9xiotvkFMzOUHo+A8OFq99kL7ITFRwcQoXOnlEfmxeDY21gzH1WT3unQLM3rD84k0AHc+nc
DnfmAYmojOjhrT8RrRo5wt9+k5//wfaBLsVFTlMwgbs4TljHvDrVCiwpxT2L+EExtxLsd7Bhc1mK
Af3C+0sz7jdhavGBR8bpHbJ87uBu0zMtUzQAcbIQzSLG6nr8KkOO7sACyIgBjyMuT464CdwlKhBK
BkGHYwcOnftawFjgWJZH2sWvitAsOL0X2qALXTmNUEtdDRW12WdhbxYKArnoFx339AFgG58RI+Zj
2mJWldFTU8I3RQ91KwzMwqwOx9T+tndCHD8hsqD9iTL5KsHSO52y/a+JzwcE3O17ffBhwBEfVUqD
Kx3O5Fjwl3kPJP0mmXM/52xkoGyph2e67TmLzvPUZYuLvZ/B8vzZFGvegAhueemxUVB5n3PYkld/
TnU7zpPfhsy8/y/bMF3k6K1aXOs3baZSWssbckiwdBy8KDzWsKUWmXh4ySG9a3YzODsDp/oubJ5a
OKdaPkO3Yuf0NIrPYZIvDr08f+ML+qaDcr5VRaMFl6tMqMyYAK2xHCvyNyoZvB57n1cPWUuN492x
6pSuvRztOzP+7TN8ylP8+oZH6RmOQvsH5Z3DjpOWpIYq+0mZwd/KLXLSmJOFlJ4Ej+g1p7ohvZko
zyoyQVvMKyT9H7J1wWy3yKYpTkjO13z3hHJWPlNgcYUU8pIjChcoESQsZ6zFkQzLhimYIMnhx7mc
mk9/FjKVlNYvmAslu+rAs0ol3iFc20eNdOAhSR1MpJ14h85kh3kYZQceWS4dpFegVFGqzEFFObdS
yyGBBvtVLQdvymPgNVLIO3u7957uD+482GODqEleJMOl+xEFcYOyzkwa5LNPZDYRP/yAdNMOSK6W
Y4E7LboFk2sxE+frn8XPqzuoj6+vr7OXVxzmHLC6+3JOgs+MKzUc/LkdkMwe/lZ1SAUgc6Sde0R6
3Gref7D/9PHeX2jHVNfvPb69e2d3G+V8oTd2Ge/wpWglZfSudU9qkb9xii1J0/bai/Ijh2aVzx/1
0pNectAuReYqIs1PtWk2D4uOgeu23J51q2TqynxusfyhHdS/76vbMxrG8h66vrPr/P7v+vWtrfXF
93+vbl2/6P/+EVfV/31i9JGca/pS4m/oDR6C/6Iryw+/XO1DCf+RjqC9+f5tZU/i9u7DB4/uP+4x
HK3R8xS+fTB74/wQQLGPMEJBZ53jEL3eR+82pfRKjemKR8zMFSsiAcvc0ts6hps7TWv8t23uNpkr
ZhPfQaB8bKD1ppWb3GkYEHoOBoy+M9m9dtU2ILimKFD0IXhOe9YU/rJ8PuZECJOj6St6H6jWDnbd
UiowQUONi5hsqS9cPAvPqKQKqL9goQVWsqgOa6WKh4iEDP5pNhgaqojcz1F4MsiUie3slsueOK9f
vGnp/ezZzeeJPk4GZfLkLe2GL1Aok7IiHI/KCMWamms4fV2VbBTYmiPScr/VXb35dR+ZTI8lpnPm
BtJMp/dkRK/sFAqCjWBlUunjlGaJtzqSEbWP1g+509N0xs0p5gp3zdd3Znp0h4j4WLwb7zZy0FQJ
ta4z/PGVyfRhu2q7X75ctLe4M1TmqJXiW+XSeh+ep3Jvi6m1hROKM/fGU2LNm9sW/QZW9hviKDSo
+/GLVvYbHW6wos4O6cVYQwNMqN9o0BYpx+O4SE8h6CWJlItzV8Enml481PyLFGe4XVuOqhNflX1s
xe+C/qhrCl5pQvFw0xuuFB7ECklSq9vtFj9l2kryKOrMDZc6rV7DpGS7vDl7w4waLuSwI6O+LY5n
diyOLdlU1p5lgacsukXDNOsYOiVCB81jUmpr9gOOvd4Wl8UGWBHa0GbmLbNMWVXKhX+re7nd93Zc
w7MySXFTuJbkNtChdfODds8jsGF1LhD8FPzX+91+cJkap0jT7Soli/1a6dgvasPeAovWKNIya5ec
1rvrDnVKRjAh3Ju5B8MmVKNC4U7avdNHc+lRSPWcAshyylfqWFKdFFUbhHbw89pJ0V0uppybj02e
arrXdEljoEv3WPQrN7XwKaoxOvQ0KprMHGreqdwv2sd88cdItez4iSYAeskIs6F+NFlCR2wgN6/x
KHdM2Snz+5SckxW3WOU7q+kIx2uxxq9GHb/2QnlR8WHvn6mrBgCt6jYMwNurPVriCMxPnALpkeFV
D0Cqs6mGKU23KaJcNmp5lOVjTx92N0ftbdH40DbECX94HbfdYjeV2OUDC8aS3/t8d2fx2bHlt0Sc
iF0X9QLJ0ZEDG9Eveufu/S7Ik2pDQFQBkBjn0gQEbNXbJ0V/kx/0lW+/dBmofM3PTBsBQhJC/0jm
UTag/2HznU7UwKqs5e0CogCUvX2pB08wrl1HYud0ZP0d0fBtguz5cfP3h8wiKJVa6N4QHAIpPJwK
du5QvXm3pK5IaQ/Fz2fF99I+l0VBqhXp6dYLy4kV/S8lrpKLTgxlm2tcyobJ5kSdwIcB7PFg+AK4
0rpa+ouroxtMjV+ecT2chiuqqwTs1NSqd90oFSDNt1xxklhd0Zrtg8HT88jHahx67FczOj12JDKg
lveXtXgt4N/eGhUwaybw10iF3Tgo2ghLC1igTWNtba2fcNHNQZ212m/0E76/JlYXHr6J1kR/o9rb
q6vi4EtlDmtyt11vajm3Qg0sFHJu6jNxpo81bDKlNQiveexiLKDvrMZamUVTF6KswosWmruxRUPH
9OSfgg8IEag1GlBp8eYWdNkCo5vl65X47d54au+UDYQybUJCHld5uZ2oKBqoE+W3wjiNKGX3hFdl
FcgyPOrgpIonQhaMHdCjzlsPHu3u/QW7PqWHwqyXmRTrlp72QC1i89OPNrz20mSt/i6DV7yaVzyH
nSH5fC53l2/zkRN/ZHKBOiOPo8QeAyUhTuVIhjwh8diOoOni1+L+MGLiM/xgfqS282VDs5t8rz2P
Fy51JoRS7SLjWMN3BkxnA24GfOrJ3uNnu2LvLn9S64mcvngxhSfxiyOE38jBXYHEb9sZGVNmQpbi
SOxWFMqJrtfDmUvFb4Oyo/ZFB+jiurgurovr4rq4Lq6L6+K6uC6ui+viurgurourvP4bor4qXgBQ
AAA=
