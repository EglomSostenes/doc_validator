# Doc Validator

Sistema de validação de documentos de candidatos com arquitetura orientada a eventos.

## Tecnologias

- **Ruby** 3.4.2
- **Rails** 8.1.3
- **PostgreSQL** 16
- **RabbitMQ** 3 (com management UI)
- **Solid Queue** (jobs assíncronos)
- **MinIO** (object storage S3-compatível)
- **Nginx** (proxy reverso com HTTPS)
- **Docker** + **Docker Compose**

---

## Pré-requisitos

- [Docker](https://docs.docker.com/get-docker/) instalado
- [Docker Compose](https://docs.docker.com/compose/) v2+

---

## Subindo a aplicação

### 1. Clone o repositório

```bash
git clone <url-do-repositorio>
cd doc_validator
```

### 2. Configure as variáveis de ambiente

```bash
cp .env.example .env
```

Edite o `.env` e preencha os valores:

```env
RAILS_ENV=development

# PostgreSQL
POSTGRES_USER=doc_validator
POSTGRES_PASSWORD=sua_senha

# RabbitMQ
RABBITMQ_USER=doc_validator
RABBITMQ_PASSWORD=sua_senha

# MinIO (object storage local)
MINIO_ACCESS_KEY=minio
MINIO_SECRET_KEY=minio123
MINIO_BUCKET=doc-validator
MINIO_ENDPOINT=http://minio:9000
MINIO_REGION=us-east-1

# Rails
RAILS_MASTER_KEY=          # conteúdo de config/master.key
SECRET_KEY_BASE=           # gerado com: bundle exec rails secret
```

### 3. Gere os certificados HTTPS locais

> ⚠️ Cada desenvolvedor deve gerar seus próprios certificados. Os arquivos **não devem ser versionados**.

#### 3.1. Instale as dependências

```bash
sudo apt update
sudo apt install -y libnss3-tools curl
```

#### 3.2. Instale o mkcert

```bash
curl -L https://github.com/FiloSottile/mkcert/releases/latest/download/mkcert-v1.4.4-linux-amd64 -o mkcert
chmod +x mkcert
sudo mv mkcert /usr/local/bin/
mkcert --version
```

#### 3.3. Instale a autoridade certificadora local (CA)

```bash
mkcert -install
```

Esse passo é essencial: faz o navegador confiar nos certificados gerados localmente.

#### 3.4. Gere os certificados

Na raiz do projeto:

```bash
mkdir -p docker/certs
cd docker/certs
mkcert localhost 127.0.0.1
```

> O mkcert pode gerar nomes com `+1`. Se isso acontecer, renomeie:
>
> ```bash
> mv localhost+1.pem localhost.pem
> mv localhost+1-key.pem localhost-key.pem
> ```

#### 3.5. Ajuste as permissões

```bash
chmod 644 docker/certs/*
```

#### 3.6. Estrutura esperada

```
docker/
  nginx/
    nginx.conf
  certs/
    localhost.pem
    localhost-key.pem
```

### 4. Build e inicialização

```bash
docker compose up --build
```

Na primeira execução o banco será criado e as migrations executadas automaticamente.

### 5. Provisione a infraestrutura do RabbitMQ

```bash
docker compose exec web rails rabbitmq:provision
```

Este passo é **obrigatório** antes do primeiro uso e sempre que os containers forem recriados com `down -v`. Ele cria o exchange, as filas e os bindings a partir do arquivo `config/rabbitmq_definitions.json`.

### 6. Crie o bucket no MinIO

Acesse o console do MinIO em `http://localhost:9001` com as credenciais `minio` / `minio123` e crie o bucket `doc-validator`.

> Se o seed ou o entrypoint já criar o bucket automaticamente, este passo pode ser pulado.

### 7. Popule o banco com dados iniciais

```bash
docker compose exec web bundle exec rails db:seed
```

Isso cria a empresa e o usuário admin padrão:

| Campo | Valor |
|-------|-------|
| E-mail | admin@docvalidator.com |
| Senha | senha123 |

### 8. Acesse a aplicação

| Serviço | URL |
|---------|-----|
| Aplicação (HTTPS) | https://localhost |
| RabbitMQ Management (dev) | http://localhost:15672 |
| RabbitMQ Management (test) | http://localhost:15673 |
| MinIO Console | http://localhost:9001 |
| E-mails (desenvolvimento) | http://localhost:3000/letter_opener |

> HTTP (`http://localhost`) é redirecionado automaticamente para HTTPS.

---

## Comandos úteis

### Containers

```bash
# Subir
docker compose up -d

# Parar (preserva dados)
docker compose stop

# Parar e remover containers (preserva volumes)
docker compose down

# Parar e remover tudo incluindo banco, filas e storage
docker compose down -v
```

### RabbitMQ

```bash
# Provisionar exchanges, filas e bindings (desenvolvimento)
docker compose exec web rails rabbitmq:provision

# Provisionar exchanges, filas e bindings (testes)
docker compose exec \
  -e RAILS_ENV=test \
  -e RABBITMQ_HOST=rabbitmq_test \
  web bin/rails rabbitmq:provision

# Verificar saúde das filas
docker compose exec web rails rabbitmq:health
```

> Sempre execute `rabbitmq:provision` após recriar os containers com `down -v`, tanto para o broker de desenvolvimento quanto para o de testes.

### Rails

```bash
# Console
docker compose exec web bundle exec rails c

# Migrations
docker compose exec web bundle exec rails db:migrate

# Rotas
docker compose exec web bundle exec rails routes
```

### Logs

```bash
# Todos os serviços
docker compose logs -f

# Apenas o Rails
docker compose logs -f web

# Apenas o worker (Solid Queue)
docker compose logs -f worker
```

---

## Testes

```bash
# Todos os testes unitários (sem RabbitMQ real)
docker compose exec -e RAILS_ENV=test web bundle exec rspec \
  --exclude-pattern "spec/integration/**/*_spec.rb"

# Arquivo específico
docker compose exec -e RAILS_ENV=test web bundle exec rspec spec/jobs/outbox_relay_job_spec.rb
```

### Testes de integração (com RabbitMQ real)

Os specs em `spec/integration/` testam o contrato com o broker de verdade usando o `rabbitmq_test` — um container dedicado, isolado do broker de desenvolvimento. Mensagens de desenvolvimento nunca são afetadas.

```bash
# Subir o RabbitMQ de testes (se ainda não estiver rodando)
docker compose up -d rabbitmq_test

# Provisionar a infraestrutura no broker de testes
docker compose exec \
  -e RAILS_ENV=test \
  -e RABBITMQ_HOST=rabbitmq_test \
  web bin/rails rabbitmq:provision

# Rodar os specs de integração
docker compose exec \
  -e RAILS_ENV=test \
  -e INTEGRATION=true \
  -e RABBITMQ_HOST=rabbitmq_test \
  web bundle exec rspec spec/integration --tag integration
```

Esses specs **não rodam no CI padrão** — são executados apenas no job `integration`, que é ativado em pushes na `main` ou em PRs com a label `integration`.

---

## RabbitMQ

### Provisionamento

A infraestrutura de filas não é criada automaticamente pela aplicação. Execute após qualquer `down -v`:

```bash
# Broker de desenvolvimento
docker compose exec web rails rabbitmq:provision

# Broker de testes
docker compose exec \
  -e RAILS_ENV=test \
  -e RABBITMQ_HOST=rabbitmq_test \
  web bin/rails rabbitmq:provision
```

### Acessando os painéis

| Broker | URL | Uso |
|--------|-----|-----|
| Desenvolvimento | http://localhost:15672 | Mensagens reais da app |
| Testes | http://localhost:15673 | Isolado para specs de integração |

As credenciais são as definidas no `.env` (`RABBITMQ_USER` / `RABBITMQ_PASSWORD`).

### Criando uma fila para visualizar mensagens

1. **Queues & Streams** → **Add a new queue**
   - Name: `doc_validator.all`
   - Durability: `Durable`
   - Clique em **Add queue**

2. Clique na fila criada → **Bindings** → **Add binding from this queue**
   - From exchange: `doc_validator.events`
   - Routing key: `document.*`
   - Clique em **Bind**

3. Para ver as mensagens: **Get messages** → ajuste o campo **Messages** → **Get Message(s)**

### Eventos publicados

| Evento | Routing Key | Quando |
|--------|-------------|--------|
| Documento criado | `document.created` | Upload de novo documento |
| Documento aprovado | `document.approved` | Aprovação por um analista |
| Documento rejeitado | `document.rejected` | Rejeição por um analista |

---

## MinIO

O MinIO é o object storage local utilizado pelo Active Storage para armazenar os arquivos anexados aos documentos. É um serviço S3-compatível que permite simular o comportamento do Amazon S3 sem depender de serviços externos.

### Acessando o console

Acesse `http://localhost:9001` com as credenciais `minio` / `minio123`.

### API S3

O endpoint da API S3 está disponível em `http://localhost:9000`. O Active Storage já está configurado para usá-lo via `MINIO_ENDPOINT`.

### Resetando o storage

Para limpar todos os arquivos armazenados:

```bash
docker compose down -v
docker compose up -d
docker compose exec web rails rabbitmq:provision
```

O volume `minio_data` é removido junto com os demais no `down -v`.

---

## E-mails em desenvolvimento

Os e-mails enviados pela aplicação são interceptados e ficam disponíveis em:

```
http://localhost:3000/letter_opener
```

---

## Arquitetura de eventos

A aplicação publica eventos no RabbitMQ via **Outbox Pattern** — garantindo zero perda de mensagens mesmo em caso de falha.

O fluxo é:

1. Ação do usuário (criar/aprovar/rejeitar documento)
2. `OutboxEvent` salvo no banco dentro da mesma transação
3. `OutboxRelayJob` verifica a saúde das filas via `RabbitMQHealth.check!`
4. Eventos publicados no RabbitMQ com publisher confirms
5. Evento marcado como `published` após confirmação
6. Limpeza automática de eventos publicados há mais de 7 dias

---

## Troubleshooting

**Certificado não confiável no navegador**

```bash
mkcert -install
# reinicie o navegador
```

**RabbitMQ sem filas após recriar os containers**

```bash
# desenvolvimento
docker compose exec web rails rabbitmq:provision

# testes
docker compose exec \
  -e RAILS_ENV=test \
  -e RABBITMQ_HOST=rabbitmq_test \
  web bin/rails rabbitmq:provision
```

**Arquivos não carregam / erro no upload**

Verifique se o bucket existe no MinIO (`http://localhost:9001`) e se as variáveis `MINIO_*` estão corretas no `.env`.

**Nginx não inicia**

```bash
docker compose logs nginx
ls docker/certs   # verifique se os certificados existem
```

**OutboxEvents acumulando em pending**

Verifique se o worker está rodando:

```bash
docker compose ps worker
docker compose logs worker --tail=20
```

**Testes de integração falhando com "Connection refused"**

Verifique se o `rabbitmq_test` está rodando e provisionado:

```bash
docker compose ps rabbitmq_test
docker compose exec \
  -e RAILS_ENV=test \
  -e RABBITMQ_HOST=rabbitmq_test \
  web bin/rails rabbitmq:health
```

---

## .gitignore

Certifique-se de que os certificados locais não sejam versionados:

```
docker/certs/*
```
