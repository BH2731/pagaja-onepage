#!/bin/sh
# Troca o rótulo fixo "web-srv-01" do index.html pelo valor de INSTANCE_LABEL.
# Executado automaticamente pela imagem oficial do Nginx antes de subir o servidor.
set -e
HTML=/usr/share/nginx/html/index.html
LABEL="${INSTANCE_LABEL:-web-srv-01}"
# Remove caracteres que quebrariam o JavaScript/sed
LABEL=$(printf '%s' "$LABEL" | tr -d '"|\\')
sed -i "s|const INSTANCE_LABEL = \"[^\"]*\";|const INSTANCE_LABEL = \"${LABEL}\";|" "$HTML"
echo "[pagaja] INSTANCE_LABEL definido como: ${LABEL}"
