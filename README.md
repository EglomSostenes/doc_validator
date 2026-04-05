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
| E-mails (desenvolvimento) | http://localhost:3000/letter_opener |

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

# Apenas o worker (Solid Queue)
docker compose logs -f worker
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

## RabbitMQ

### Acessando o painel

Acessa `http://localhost:15672` com as credenciais definidas no `.env` (`RABBITMQ_USER` / `RABBITMQ_PASSWORD`).

### Criando uma fila para visualizar mensagens

1. **Queues & Streams** → **Add a new queue**
   - Name: `doc_validator.all`
   - Durability: `Durable`
   - Clica em **Add queue**

2. Clica na fila criada → **Bindings** → **Add binding from this queue**
   - From exchange: `doc_validator.events`
   - Routing key: `document.*`
   - Clica em **Bind**

3. Para ver as mensagens: **Get messages** → ajusta o campo **Messages** para a quantidade desejada → **Get Message(s)**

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

## E-mails em desenvolvimento

Os e-mails enviados pela aplicação (ex: recuperação de senha) não são entregues de verdade — são interceptados e ficam disponíveis em:

```
http://localhost:3000/letter_opener
```

Para testar o fluxo de recuperação de senha:

1. Acessa `http://localhost:3000/users/password/new`
2. Preenche o e-mail e clica em **Enviar instruções**
3. Acessa `http://localhost:3000/letter_opener` para visualizar o e-mail com o link de redefinição

---

## Arquitetura de eventos

A aplicação publica eventos no RabbitMQ via **Outbox Pattern** — garantindo zero perda de mensagens mesmo em caso de falha.

O fluxo é:

1. Ação do usuário (criar/aprovar/rejeitar documento)
2. `OutboxEvent` salvo no banco dentro da mesma transação
3. `OutboxRelayJob` agendado via Solid Queue publica no RabbitMQ a cada 30 segundos
4. Evento marcado como `published` após confirmação
5. Limpeza automática de eventos publicados há mais de 7 dias (produção)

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

# Mailer
APP_HOST=seu_dominio.com
SMTP_HOST=smtp.seu_provedor.com
SMTP_PORT=587
SMTP_DOMAIN=seu_dominio.com
SMTP_USER=seu_usuario_smtp
SMTP_PASSWORD=sua_senha_smtp
```

E execute:

```bash
docker compose up --build
```