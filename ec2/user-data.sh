#!/bin/bash
# =====================================================================
#  User data da EC2 (Amazon Linux 2023) — Fase 1
#  Cole este conteúdo em "Advanced details > User data" ao criar a
#  instância. Ele instala Docker + Git, baixa o repositório e já publica
#  a one-page na porta 80.
#
#  >>> ALTERE a linha REPO_URL para o endereço do SEU repositório <<<
# =====================================================================
REPO_URL="https://github.com/BH2731/pagaja-onepage.git"
INSTANCE_LABEL="pagaja-ec2-01"

dnf update -y
dnf install -y docker git
systemctl enable --now docker
usermod -aG docker ec2-user

# Primeira publicação (o pipeline substitui este contêiner nos próximos deploys)
git clone "$REPO_URL" /opt/pagaja-onepage
cd /opt/pagaja-onepage
docker build -t pagaja-onepage:local .
docker run -d --name pagaja --restart unless-stopped \
  -p 80:80 -e INSTANCE_LABEL="$INSTANCE_LABEL" pagaja-onepage:local
