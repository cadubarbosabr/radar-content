#!/bin/bash
# Gera instalar-resumo.sh: um único arquivo com a área Resumo da Semana dentro.
set -eu
cd "$(dirname "$0")"
{ cat instalador-base.sh; echo '#PACOTE'; tar czf - --owner=0 --group=0 .htaccess index.php estilo.css edicoes.json | base64 -w 76; } > "${1:-instalar-resumo.sh}"
