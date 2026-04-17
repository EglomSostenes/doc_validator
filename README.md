# Doc Validator

Sistema de validação de documentos de candidatos com arquitetura orientada a eventos.

## Tecnologias

- **Ruby** 3.4.2
- **Rails** 8.1.3
- **PostgreSQL** 16
- **RabbitMQ** 3 (com management UI)
- **Solid Queue** (jobs assíncronos)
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

> O mkcert pode gerar nomes com `+1`. Se isso acontecer, renomeie para manter consistência:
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

### 5. Popule o banco com dados iniciais

Em outro terminal:

```bash
docker compose exec web bundle exec rails db:seed
```

Isso cria a empresa e o usuário admin padrão:

| Campo | Valor |
|-------|-------|
| E-mail | admin@docvalidator.com |
| Senha | senha123 |

### 6. Acesse a aplicação

| Serviço | URL |
|---------|-----|
| Aplicação (HTTPS) | https://localhost |
| RabbitMQ Management | http://localhost:15672 |
| E-mails (desenvolvimento) | http://localhost:3000/letter_opener |

> HTTP (`http://localhost`) é redirecionado automaticamente para HTTPS. O navegador deve exibir conexão segura sem warnings.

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

# Apenas o Nginx
docker compose logs -f nginx
```

---

## Testes

```bash
# Sem lint
docker compose exec -e RAILS_ENV=test web bundle exec rspec spec

# Com lint
docker compose exec web bundle exec rspec LINT=true

# Arquivo específico
docker compose exec -e RAILS_ENV=test web bundle exec rspec spec/models/outbox_event_spec.rb

```

Localmente (sem Docker):

```bash
bundle exec rspec
LINT=true bundle exec rspec
```

---

## RabbitMQ

### Acessando o painel

Acesse `http://localhost:15672` com as credenciais definidas no `.env` (`RABBITMQ_USER` / `RABBITMQ_PASSWORD`).

### Criando uma fila para visualizar mensagens

1. **Queues & Streams** → **Add a new queue**
   - Name: `doc_validator.all`
   - Durability: `Durable`
   - Clique em **Add queue**

2. Clique na fila criada → **Bindings** → **Add binding from this queue**
   - From exchange: `doc_validator.events`
   - Routing key: `document.*`
   - Clique em **Bind**

3. Para ver as mensagens: **Get messages** → ajuste o campo **Messages** para a quantidade desejada → **Get Message(s)**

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

1. Acesse `http://localhost:3000/users/password/new`
2. Preencha o e-mail e clique em **Enviar instruções**
3. Acesse `http://localhost:3000/letter_opener` para visualizar o e-mail com o link de redefinição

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

---

## Troubleshooting

**Certificado não confiável no navegador**

Execute novamente e reinicie o navegador:

```bash
mkcert -install
```

**Nginx não inicia**

```bash
docker logs nginx
```

**Erro de conexão HTTPS**

Verifique se os arquivos de certificado existem:

```bash
ls docker/certs
```

---

## .gitignore

Certifique-se de que os certificados locais não sejam versionados:

```
docker/certs/*
```