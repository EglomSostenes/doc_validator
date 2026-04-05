# Doc Validator

Sistema de validação de documentos de candidatos com arquitetura orientada a eventos.

## Tecnologias

- **Ruby** 3.4.2
- **Rails** 8.1.3
- **PostgreSQL** 16
- **RabbitMQ** 3 (com management UI)
- **Solid Queue** (jobs assíncronos)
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

# Rails
RAILS_MASTER_KEY=          # conteúdo de config/master.key
SECRET_KEY_BASE=           # gerado com: bundle exec rails secret
```


### 3. Build e inicialização

```bash
docker compose up --build
```

Na primeira execução o banco será criado e as migrations executadas automaticamente.

### 4. Popule o banco com dados iniciais

Em outro terminal:

```bash
docker compose exec web bundle exec rails db:seed
```

Isso cria a empresa e o usuário admin padrão:

| Campo | Valor |
|-------|-------|
| E-mail | admin@docvalidator.com |
| Senha | senha123 |

### 5. Acesse a aplicação

| Serviço | URL |
|---------|-----|
| Aplicação | http://localhost:3000 |
| RabbitMQ Management | http://localhost:15672 |

---

## Comandos úteis

### Containers

```bash
# Subir
docker compose up

# Subir em background
docker compose up -d

# Parar (preserva dados)
docker compose stop

# Parar e remover containers (preserva volumes)
docker compose down

# Parar e remover tudo incluindo banco e filas
docker compose down -v
```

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
```

---

## Testes

```bash
# Sem lint
docker compose exec web bundle exec rspec

# Com lint
docker compose exec web bundle exec rspec LINT=true

# Arquivo específico
docker compose exec web bundle exec rspec spec/models/outbox_event_spec.rb
```

Localmente (sem Docker):

```bash
bundle exec rspec
LINT=true bundle exec rspec
```

---

## Arquitetura de eventos

A aplicação publica eventos no RabbitMQ via **Outbox Pattern** — garantindo zero perda de mensagens mesmo em caso de falha.

### Eventos publicados

| Evento | Routing Key | Quando |
|--------|-------------|--------|
| Documento criado | `document.created` | Upload de novo documento |
| Documento aprovado | `document.approved` | Aprovação por um analista |
| Documento rejeitado | `document.rejected` | Rejeição por um analista |

### Exchange

- **Nome:** `doc_validator.events`
- **Tipo:** Topic
- **Durável:** sim

Consumidores em qualquer linguagem podem se inscrever usando o padrão `document.*` ou routing keys específicas.

---

## Desenvolvimento local (sem Docker)

Requer PostgreSQL e RabbitMQ instalados localmente.

```bash
bundle install
bin/dev
```

---

## Produção

Para produção, atualize o `.env` com:

```env
RAILS_ENV=production
DATABASE_URL=postgresql://usuario:senha@host:5432/doc_validator_production
RABBITMQ_HOST=seu_host_rabbitmq
RAILS_MASTER_KEY=sua_master_key
SECRET_KEY_BASE=seu_secret_key_base
```

E execute:

```bash
docker compose up --build
```
