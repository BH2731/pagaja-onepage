# PagaJá · One-Page na AWS

**LAB11 – Projeto Cloud · DevOps · Turma A · Case 4 (Fintech · Meios de Pagamento)**

One-page institucional da PagaJá hospedada em uma instância **Amazon EC2**, empacotada em
**Docker** e implantada automaticamente por um pipeline **CI/CD no GitHub Actions** a cada
alteração na branch `main`.

## Integrantes

| Nome | RA |
|---|---|
| Bernardo Henrique Silva Corte | 26174736 |
| Gabriel Ferreira Moreno | (preencher) |

## Arquitetura

```
 desenvolvedor ──git push──▶ GitHub (repositório)
                                │
                                ▼
                         GitHub Actions
        ┌───────────────────────┼─────────────────────────┐
        │ CI                    │ CD                      │
        │ • lint HTML           │ • build + push imagem   │
        │ • lint Dockerfile     │   → ghcr.io             │
        │ • build + teste       │ • deploy via SSH ───────────▶ Amazon EC2 (Ubuntu)
        └───────────────────────┴─────────────────────────┘      Docker · Nginx · porta 80
                                                                       ▲
                                                     usuário ──HTTP────┘
```

## Tecnologias

| Camada | Tecnologia | Papel |
|---|---|---|
| Computação | Amazon EC2 (t3.micro, Ubuntu) | Servidor que hospeda a aplicação |
| Contêiner | Docker + Nginx Alpine | Empacota e serve a página estática |
| Repositório | GitHub | Versionamento e rastreabilidade do código |
| Registro de imagens | GitHub Container Registry (ghcr.io) | Armazena cada versão da imagem |
| Pipeline | GitHub Actions | Automação de CI/CD |

## Estrutura do repositório

```
.
├── .github/workflows/ci-cd.yml   # pipeline CI/CD
├── docker/
│   ├── nginx.conf                # rota /health, cabeçalhos de segurança, gzip
│   └── 40-instance-label.sh      # injeta o rótulo da instância no rodapé
├── ec2/user-data.sh              # provisionamento inicial da EC2
├── site/index.html               # one-page da PagaJá
└── Dockerfile                    # definição da imagem
```

## Pipeline CI/CD

O workflow `CI/CD PagaJá` é disparado em todo `push` e `pull request` na `main`,
e também pode ser executado manualmente.

| Job | Etapa | O que faz |
|---|---|---|
| `ci` | Integração contínua | Valida o HTML (htmlhint) e o Dockerfile (hadolint), constrói a imagem, sobe um contêiner de teste e verifica a rota `/health` e o conteúdo da página |
| `build-push` | Entrega contínua | Publica a imagem no `ghcr.io` com duas tags: `latest` e o hash curto do commit |
| `deploy` | Implantação contínua | Conecta na EC2 via SSH, baixa a nova imagem, substitui o contêiner e executa um *smoke test* no IP público |

Os jobs de CD só rodam se o CI passar, e apenas para a branch `main`, de modo que uma versão
com erro não chega ao servidor. Cada versão publicada aparece no rodapé da página no formato
`pagaja-ec2-01 · v<commit>`, o que permite verificar qual commit está em produção.

### Configuração necessária (Settings → Secrets and variables → Actions)

| Tipo | Nome | Conteúdo |
|---|---|---|
| Secret | `EC2_SSH_KEY` | Chave privada (.pem) de acesso à instância |
| Variable | `EC2_HOST` | IP público da EC2 |
| Variable | `EC2_USER` | Usuário SSH (`ubuntu`) |

## Dockerfile

- Base `nginx:1.27-alpine`, imagem leve (~50 MB).
- Copia a página e a configuração do Nginx.
- Variável `INSTANCE_LABEL`, aplicada na inicialização do contêiner, identifica qual servidor
  e qual versão atenderam a requisição.
- `HEALTHCHECK` consulta `/health` a cada 30 s; o Docker marca o contêiner como `unhealthy`
  se a página parar de responder.
- No servidor, o contêiner roda com `--restart unless-stopped` e volta sozinho após
  reinicializações da instância.

Execução local:

```bash
docker build -t pagaja-onepage .
docker run -p 8080:80 -e INSTANCE_LABEL=local pagaja-onepage
# http://localhost:8080
```

## Relação com o case PagaJá

- **Disponibilidade (meta de 99,95%):** healthcheck no contêiner, reinício automático e
  smoke test após cada deploy.
- **Escala e picos de campanha:** a aplicação é uma imagem imutável e versionada, que pode
  ser executada em várias instâncias atrás de um balanceador sem alteração de código.
- **Turnover na TI (18%):** o processo de publicação está descrito em código (Dockerfile e
  workflow) e não depende do conhecimento de uma pessoa específica.
- **Rastreabilidade:** cada versão em produção corresponde a um commit identificável.

## Segurança e melhorias futuras

- A porta 22 está aberta para permitir o deploy a partir dos runners do GitHub. Em produção,
  o recomendado seria usar AWS Systems Manager (SSM) ou um runner self-hosted.
- Adicionar HTTPS (certificado via ACM + Application Load Balancer).
- Auto Scaling Group com múltiplas instâncias para alta disponibilidade real.
