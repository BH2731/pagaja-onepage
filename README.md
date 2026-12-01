# PagaJá · One-Page na AWS — LAB11 Projeto Cloud (Case 4)

One-page da **PagaJá** (Fintech · Meios de Pagamento) publicada em uma **EC2**, empacotada em **Docker** e
implantada automaticamente por um pipeline **CI/CD no GitHub Actions**.

## Integrantes

| Nome | RA |
|---|---|
| Bernardo Henrique Silva Corte | 26174736 |
| Gabriel Ferreira Moreno | __________ |

## Arquitetura

```
 dev ──git push──▶ GitHub (repositório)
                      │
                      ▼
              GitHub Actions
   ┌──────────────────┼────────────────────┐
   │ CI               │ CD                 │
   │ lint HTML        │ build + push       │
   │ lint Dockerfile  │   ghcr.io          │
   │ build + teste    │ deploy SSH ──────────▶ EC2 (Amazon Linux 2023)
   └──────────────────┴────────────────────┘     Docker: nginx + one-page :80
                                                       ▲
                                          navegador ───┘ http://IP-PÚBLICO
```

| Arquivo | Para que serve |
|---|---|
| `site/index.html` | One-page do Case 4 (PagaJá) |
| `Dockerfile` | Imagem Nginx Alpine com a página, healthcheck e rótulo configurável |
| `docker/nginx.conf` | Rota `/health`, cabeçalhos de segurança, gzip |
| `docker/40-instance-label.sh` | Injeta `INSTANCE_LABEL` no rodapé ao subir o contêiner |
| `.github/workflows/ci-cd.yml` | Pipeline CI/CD (3 jobs: `ci` → `build-push` → `deploy`) |
| `ec2/user-data.sh` | Script de inicialização da EC2 (instala Docker e publica a página) |

---

## Passo a passo

### Fase 2 · GitHub (faça primeiro — a EC2 baixa o código daqui)
1. Crie um repositório **público** chamado `pagaja-onepage` em github.com/new (sem README).
2. Na pasta deste projeto:
   ```bash
   git init -b main
   git add .
   git commit -m "One-page PagaJá + Dockerfile + pipeline CI/CD"
   git remote add origin https://github.com/BH2731/pagaja-onepage.git
   git push -u origin main
   ```
   O primeiro push já roda o job **CI**. Os jobs de CD vão falhar até a EC2 existir — normal.

📸 **Evidência Fase 2:** página do repositório mostrando arquivos, commits e o link.

### Fase 1 · EC2 + página no ar
1. Console AWS → **EC2 → Launch instance**
   - Nome: `pagaja-ec2-01` · AMI: **Amazon Linux 2023** · Tipo: **t2.micro / t3.micro** (free tier)
   - **Key pair:** crie uma nova (`pagaja-key`, formato `.pem`) e guarde o arquivo.
   - **Security group:** libere **HTTP (80)** de `0.0.0.0/0` e **SSH (22)** de `0.0.0.0/0`
     (o GitHub Actions conecta de IPs variáveis — ver nota de segurança no fim).
   - **Advanced details → User data:** cole o conteúdo de `ec2/user-data.sh`
     (confira a linha `REPO_URL`).
2. Aguarde ~2–3 min e acesse `http://IP-PÚBLICO` no navegador.
   O rodapé deve mostrar **"Servido por pagaja-ec2-01"**.

📸 **Evidência Fase 1:** navegador com o IP público na barra de endereço e o rótulo no rodapé.

### Fase 3 · Pipeline CI/CD (GitHub Actions)
1. No repositório: **Settings → Secrets and variables → Actions**
   - aba **Secrets** → `EC2_SSH_KEY` = conteúdo inteiro do arquivo `pagaja-key.pem`
   - aba **Variables** → `EC2_HOST` = IP público da EC2
2. **Actions → CI/CD PagaJá → Run workflow** (ou faça um novo push).
3. O pipeline executa:
   - **CI · lint, build e teste** — valida HTML e Dockerfile, constrói a imagem e testa o contêiner
   - **CD · publicar imagem** — envia para `ghcr.io/bh2731/pagaja-onepage` (tags `latest` e commit)
   - **CD · deploy na EC2** — via SSH, troca o contêiner e faz *smoke test* no IP público
4. Recarregue a página: o rodapé passa a mostrar **"pagaja-ec2-01 · v1a2b3c4"** (hash do commit).

**Para demonstrar o CD no vídeo:** edite algo visível em `site/index.html` (ex.: um título), faça
commit + push, mostre o pipeline rodando e recarregue a página — o texto e a versão no rodapé mudam.

📸 **Evidência Fase 3:** grafo dos 3 jobs concluídos + aba Actions com o histórico de execuções.

### Fase 4 · Dockerfile (IaaS)
- `Dockerfile`: base `nginx:1.27-alpine`, copia a página e a config, define `INSTANCE_LABEL`,
  expõe a porta 80 e declara `HEALTHCHECK` em `/health`.
- Uso no pipeline: `docker build` no job CI, `build-push-action` no job de publicação e
  `docker run` na EC2 no job de deploy.
- Teste local (opcional): `docker build -t pagaja . && docker run -p 8080:80 pagaja` → http://localhost:8080

📸 **Evidência Fase 4:** o `Dockerfile` aberto + os passos de build/push/run no log do pipeline.
Na EC2 (opcional): `docker ps` mostrando o contêiner `pagaja` com status `healthy`.

---

## Roteiro sugerido para o vídeo
1. **Identificação** — nome, RA, Case 4 · PagaJá (Fintech: escala, integração, KPIs, turnover na TI).
2. **Arquitetura** — o diagrama acima: GitHub → Actions → ghcr.io → EC2/Docker.
3. **Demonstração CI/CD** — alterar a página, push, jobs rodando, página atualizada com nova versão.
4. **Ligação com o case** — healthcheck e smoke test (disponibilidade-alvo 99,95%),
   deploy automatizado e documentado (reduz dependência de pessoas, relevante com 18% de turnover).

## Nota de segurança
SSH aberto para `0.0.0.0/0` facilita o lab, mas em produção o ideal seria usar
**AWS Systems Manager (SSM)** ou um runner self-hosted, sem porta 22 exposta. Vale citar no relatório.
Ao terminar a disciplina, **encerre (Terminate) a instância** para não gerar custo.
