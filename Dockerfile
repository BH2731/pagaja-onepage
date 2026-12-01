# =====================================================================
#  PagaJá · One-Page  —  imagem Docker (Fase 4 · IaaS)
#  Base: Nginx Alpine (leve, ~50 MB) servindo a página estática.
# =====================================================================
FROM nginx:1.27-alpine

LABEL org.opencontainers.image.title="pagaja-onepage" \
      org.opencontainers.image.description="One-page da PagaJá (Case 4 · LAB11 Projeto Cloud)"

# Rótulo exibido no rodapé da página ("Servido por ...").
# Pode ser sobrescrito no "docker run -e INSTANCE_LABEL=..." (o pipeline faz isso).
ENV INSTANCE_LABEL="web-srv-01"

# Configuração do Nginx (rota /health + cabeçalhos de segurança)
COPY docker/nginx.conf /etc/nginx/conf.d/default.conf

# Script executado pelo Nginx na inicialização: injeta o INSTANCE_LABEL no HTML
COPY docker/40-instance-label.sh /docker-entrypoint.d/40-instance-label.sh
RUN chmod +x /docker-entrypoint.d/40-instance-label.sh

# Conteúdo da página
COPY site/ /usr/share/nginx/html/

EXPOSE 80

# O Docker marca o contêiner como "unhealthy" se a página parar de responder
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD ["sh", "-c", "wget -qO- http://127.0.0.1/health || exit 1"]
