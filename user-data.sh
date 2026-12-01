#!/bin/bash
# =====================================================================
#  User data da EC2 — provisionamento inicial
#  Instala Docker + Git, baixa o repositório e publica a one-page na
#  porta 80. Os deploys seguintes são feitos pelo pipeline CI/CD.
#  Compatível com Ubuntu (apt) e Amazon Linux 2023 (dnf).
# =====================================================================
REPO_URL="https://github.com/BH2731/pagaja-onepage.git"
INSTANCE_LABEL="pagaja-ec2-01"

if command -v apt-get >/dev/null 2>&1; then
  apt-get update -y
  apt-get install -y docker.io git
  SSH_USER=ubuntu
else
  dnf install -y docker git
  SSH_USER=ec2-user
fi

systemctl enable --now docker
usermod -aG docker "$SSH_USER"

git clone "$REPO_URL" /opt/pagaja-onepage
cd /opt/pagaja-onepage
docker build -t pagaja-onepage:local .
docker run -d --name pagaja --restart unless-stopped \
  -p 80:80 -e INSTANCE_LABEL="$INSTANCE_LABEL" pagaja-onepage:local
