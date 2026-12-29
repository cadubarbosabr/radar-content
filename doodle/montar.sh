#!/bin/bash
# Gera o instalar-doodle.sh com o que vai para o site. Rodar depois de mudar datas.json, arte ou código.
set -eu
cd "$(dirname "$0")"; php testar.php | tail -1
{ cat instalador-base.sh; echo '#PACOTE'; tar czf - --owner=0 --group=0 doodle.php doodle.css datas.json arte | base64 -w 76; } > instalar-doodle.sh
bash -n instalar-doodle.sh
