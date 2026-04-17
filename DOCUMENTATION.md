# Doc Validator — Documentação Técnica

## Sumário

1. [Visão Geral](#visão-geral)
2. [Arquitetura](#arquitetura)
3. [Tecnologias](#tecnologias)
4. [Design System](#design-system)
5. [Fluxos de Negócio](#fluxos-de-negócio)
6. [Arquitetura de Eventos](#arquitetura-de-eventos)
7. [Jobs e Agendamentos](#jobs-e-agendamentos)
8. [Autenticação e Autorização](#autenticação-e-autorização)
9. [Testes](#testes)
10. [Infraestrutura](#infraestrutura)
11. [Considerações para Produção](#considerações-para-produção)

---

## Visão Geral

O Doc Validator é um sistema web para gerenciamento e validação de documentos de candidatos. Empresas cadastram candidatos, enviam documentos para validação e analistas aprovam ou rejeitam esses documentos. Cada ação gera um evento publicado no RabbitMQ, permitindo que outras aplicações consumam e reajam a essas mudanças em tempo real.

---

## Arquitetura

O projeto segue uma arquitetura em camadas com separação clara de responsabilidades:

```
app/
├── commands/          # Encapsulam operações de negócio (criar, aprovar, rejeitar)
├── controllers/       # Orquestram o fluxo HTTP
├── jobs/              # Processamento assíncrono
├── models/            # Entidades e regras de dados
├── repositories/      # Abstração de acesso a dados
├── services/          # Lógica de infraestrutura (publicação de eventos)
└── views/             # Interface do usuário
```

### Modelos principais

| Modelo | Responsabilidade |
|--------|-----------------|
| `Company` | Empresa dona dos candidatos e usuários |
| `User` | Usuário autenticado com papel (admin/analyst) |
| `Candidate` | Candidato vinculado a uma empresa |
| `ValidationDocument` | Documento enviado para validação |
| `DocumentActivity` | Histórico de ações sobre um documento |
| `OutboxEvent` | Fila persistente de eventos a publicar |

### Relacionamentos

```
Company
├── has_many :users
└── has_many :candidates
        └── has_many :validation_documents
                    ├── has_many :document_activities
                    ├── has_one_attached :file (Active Storage)
                    └── has_many :outbox_events (via criação)
```

---

## Tecnologias

### Desenvolvimento

| Tecnologia | Versão | Uso |
|------------|--------|-----|
| Ruby | 3.4.2 | Linguagem principal |
| Rails | 8.1.3 | Framework web |
| PostgreSQL | 16 | Banco de dados principal |
| RabbitMQ | 3 | Message broker para eventos |
| Solid Queue | — | Processamento de jobs assíncronos |
| Solid Cache | — | Cache em banco de dados |
| Solid Cable | — | Action Cable em banco de dados |
| Nginx | — | Proxy reverso com HTTPS |
| Devise | — | Autenticação de usuários |
| Bunny | — | Client Ruby para RabbitMQ |
| Kaminari | — | Paginação |
| Turbo/Stimulus | — | Interatividade sem JavaScript complexo |
| Tailwind CSS | — | Utilitários de estilo |
| Active Storage | — | Upload e armazenamento de arquivos |
| Letter Opener Web | — | Interceptação de e-mails em desenvolvimento |
| RSpec | — | Framework de testes |
| FactoryBot | — | Factories para testes |

### Possibilidades em Produção

| Necessidade | Opção Recomendada | Alternativa |
|-------------|------------------|-------------|
| Servidor web | Puma (já incluso) | Passenger |
| Proxy reverso | Nginx (já incluso) | Caddy |
| Deploy | Kamal (já incluso) | Render, Fly.io |
| Armazenamento de arquivos | Amazon S3 | Google Cloud Storage |
| E-mail transacional | SendGrid | Mailgun, Postmark |
| Monitoramento | Sentry | Honeybadger |
| Métricas | Datadog | New Relic |
| RabbitMQ gerenciado | CloudAMQP | Amazon MQ |
| PostgreSQL gerenciado | Amazon RDS | Supabase |

---

## Design System

### Filosofia

O projeto não depende de frameworks CSS de componentes como Bootstrap ou DaisyUI. Em vez disso, adota um **design system próprio** baseado em classes semânticas definidas no `components.css`, combinado com utilitários do Tailwind CSS para ajustes pontuais de layout.

### Estrutura de arquivos CSS

```
app/assets/
├── tailwind/
│   └── application.css     # Entrada do Tailwind — importa o components
└── stylesheets/
    └── components.css      # Todas as classes semânticas do sistema
```

O arquivo `application.css` do Tailwind importa o `components.css`:

```css
@import "tailwindcss";
@import "../stylesheets/components";
```

### Categorias de classes

**Layout**
- `.page-header` — cabeçalho de página com título e ação principal
- `.docs-grid` — grid responsivo de 2 colunas (tabela + preview)
- `.new-doc-grid` — grid responsivo de 2 colunas (formulário + dicas)
- `.candidates-grid` — grid de cards responsivo com `auto-fill`

**Cards**
- `.card` — container branco com borda e sombra sutil
- `.card-header` — cabeçalho do card com fundo cinza
- `.card-title` — label em caixa alta e tom discreto
- `.card-body` — padding interno do card

**Tabela**
- `.table` — tabela com hover e separadores
- `.table-wrapper` — scroll horizontal em telas pequenas
- `.row-selected` — linha destacada em azul claro
- `.table-link` — link com ícone inline
- `.table-link-icon` — ícone quadrado arredondado

**Badges de status**
- `.badge.badge-pending` — amarelo para pendente
- `.badge.badge-approved` — verde para aprovado
- `.badge.badge-rejected` — vermelho para rejeitado

**Botões**
- `.btn` — base de botão com flex e transição
- `.btn-primary` — azul sólido
- `.btn-success` — verde pastel
- `.btn-danger` — vermelho pastel
- `.btn-cancel` — transparente com borda
- `.btn-ghost` — sem fundo, para ações secundárias
- `.btn-sm` — variante menor

**Formulários**
- `.form-label` — label com peso médio
- `.form-input` — input padronizado com foco azul
- `.form-select` — select com seta customizada
- `.form-group` — agrupamento com margem inferior
- `.form-hint` — texto de ajuda em cinza
- `.form-error` — texto de erro em vermelho
- `.file-upload-area` — área de upload com drag-and-drop visual

**Estados vazios**
- `.empty-state` — container centralizado com ícone
- `.empty-state-icon` — círculo azul claro com ícone
- `.empty-state-title` — título do estado vazio
- `.empty-state-text` — descrição do estado vazio

**Paginação**
- `.pagination` — container flex centralizado
- `.pagination-page` — número de página
- `.pagination-page-current` — página atual em azul
- `.pagination-btn` — botões anterior/próximo
- `.pagination-gap` — reticências entre páginas

**Busca e filtros**
- `.search-wrapper` — container com ícone sobreposto
- `.search-input` — input de busca com padding para o ícone
- `.filters-wrapper` — container flex para múltiplos filtros
- `.filter-select` — select estilizado para filtros

**Modal**
- `.modal-backdrop` — overlay fixo semitransparente
- `.modal` — container branco centralizado
- `.modal-header` — cabeçalho com ícone e título
- `.modal-body` — corpo com padding
- `.modal-footer` — rodapé com botões alinhados à direita

**Drawer (histórico)**
- `.drawer-backdrop` — overlay fixo com drawer à direita
- `.drawer` — painel lateral deslizante
- `.drawer-header` — cabeçalho com título e botão fechar
- `.drawer-body` — conteúdo com scroll

**Timeline**
- `.timeline` — lista de atividades verticais
- `.timeline-item` — item com ícone e linha conectora
- `.timeline-icon-created/approved/rejected` — cores por ação
- `.timeline-content` — texto e metadados da atividade
- `.timeline-reason` — motivo destacado em bloco

**Autenticação**
- `.auth-wrapper` — tela de login centralizada verticalmente
- `.auth-card` — card de autenticação com sombra
- `.auth-header` — logo, título e subtítulo
- `.auth-submit` — botão de submit largura total

---

## Fluxos de Negócio

### Criação de documento

```
Usuário acessa /candidates/:id/validation_documents/new
        ↓
Preenche tipo, descrição e anexa arquivo
        ↓
POST /candidates/:id/validation_documents
        ↓
ValidationDocuments::Create.call(candidate:, params:, user:)
        ↓
Transação:
  ├── document.save!                    → cria ValidationDocument
  ├── log_activity(action: :created)    → cria DocumentActivity
  └── OutboxEventRepository.record(...)  → cria OutboxEvent (pending)
        ↓
::OutboxRelayJob.perform_later
        ↓
Redirect para listagem com notice
```

### Aprovação de documento

```
Usuário clica em "Aprovar" na listagem
        ↓
GET /candidates/:id/validation_documents/:id/confirm_approve
        ↓
Modal abre com campo de motivo (opcional)
        ↓
Usuário preenche motivo e confirma
        ↓
PATCH /candidates/:id/validation_documents/:id/approve
        ↓
ValidationDocuments::Approve.call(document:, user:, reason:)
        ↓
Transação:
  ├── ensure_pending!                    → valida transição de status
  ├── document.update!(status: :approved)
  ├── log_activity(action: :approved)   → cria DocumentActivity
  └── OutboxEventRepository.record(...)  → cria OutboxEvent (pending)
        ↓
::OutboxRelayJob.perform_later
        ↓
Redirect para listagem com notice
```

### Rejeição de documento

```
Usuário clica em "Rejeitar" na listagem
        ↓
GET /candidates/:id/validation_documents/:id/confirm_reject
        ↓
Modal abre com campo de motivo (obrigatório)
        ↓
Usuário preenche motivo e confirma
        ↓
PATCH /candidates/:id/validation_documents/:id/reject
        ↓
ValidationDocuments::Reject.call(document:, user:, reason:)
        ↓
Transação:
  ├── ensure_pending!                    → valida transição de status
  ├── ensure_reason!                     → motivo é obrigatório
  ├── document.update!(status: :rejected)
  ├── log_activity(action: :rejected)   → cria DocumentActivity
  └── OutboxEventRepository.record(...)  → cria OutboxEvent (pending)
        ↓
::OutboxRelayJob.perform_later
        ↓
Redirect para listagem com alert
```

### Regras de transição de status

```
pending → approved   ✅ permitido
pending → rejected   ✅ permitido
approved → rejected  ❌ InvalidTransitionError
rejected → approved  ❌ InvalidTransitionError
approved → approved  ❌ InvalidTransitionError
rejected → rejected  ❌ InvalidTransitionError
```

---

## Arquitetura de Eventos

### Padrão Outbox

O projeto implementa o **Outbox Pattern** para garantir que nenhum evento seja perdido, mesmo em caso de falha do RabbitMQ ou do worker.

A garantia é possível porque o `OutboxEvent` é salvo **na mesma transação** que a operação de negócio. Se a transação falhar, o evento também não é criado. Se o RabbitMQ estiver fora, o evento permanece em `pending` até ser publicado com sucesso.

```
┌─────────────────────────────────────┐
│         Transação do banco          │
│                                     │
│  update document status             │
│  create document_activity           │
│  create outbox_event (pending)      │
│                                     │
└─────────────────────────────────────┘
              ↓ commit
┌─────────────────────────────────────┐
│         OutboxRelayJob              │
│         (a cada 30 segundos)        │
│                                     │
│  busca outbox_events publishable    │
│  publica no RabbitMQ                │
│  aguarda publisher confirm          │
│  marca como published               │
│                                     │
└─────────────────────────────────────┘
```

### Resiliência e Retry com Backoff Escalonado

O sistema implementa uma política de retry automático com backoff escalonado para lidar com falhas transitórias no RabbitMQ (queda, reinicialização, instabilidade de rede).

#### Campos de controle na tabela `outbox_events`

| Campo | Tipo | Descrição |
|-------|------|-----------|
| `retry_count` | integer (default: 0) | Número de tentativas já realizadas |
| `retry_after` | datetime (nullable) | Momento a partir do qual o evento pode ser retentado |

#### Intervalos de retry

```ruby
RETRY_INTERVALS = [1.minute, 3.minutes, 5.minutes, 30.minutes, 1.hour].freeze
MAX_RETRIES = 5
```

| Tentativa | Intervalo até próximo retry |
|-----------|----------------------------|
| 1ª falha  | 1 minuto                   |
| 2ª falha  | 3 minutos                  |
| 3ª falha  | 5 minutos                  |
| 4ª falha  | 30 minutos                 |
| 5ª falha  | — (marca como `failed`)    |

#### Ciclo de vida de um evento com falhas

```
pending → falha → retry_count=1, retry_after=agora+1min,  status=pending
pending → falha → retry_count=2, retry_after=agora+3min,  status=pending
pending → falha → retry_count=3, retry_after=agora+5min,  status=pending
pending → falha → retry_count=4, retry_after=agora+30min, status=pending
pending → falha → retry_count=5,                          status=failed  ← definitivo
```

O scope `publishable` respeita o `retry_after`:

```ruby
scope :publishable, -> {
  where(status: :pending)
    .where("retry_after IS NULL OR retry_after <= ?", Time.current)
    .order(created_at: :asc)
}
```

O status `failed` tem significado permanente: o evento esgotou todas as tentativas e não será retentado automaticamente.

### Publisher Confirms

O `EventPublisher` utiliza **publisher confirms** do RabbitMQ para garantir que a mensagem foi realmente recebida pelo broker antes de marcar o evento como `published`. Caso o broker não confirme a entrega, um erro é lançado e o retry é acionado normalmente.

```ruby
raise "RabbitMQ não confirmou a entrega da mensagem" unless RabbitMQ.channel.wait_for_confirms
```

### Reconexão Automática

O módulo `RabbitMQ` detecta conexões mortas antes de cada operação e as reconecta automaticamente. Em caso de erro, `RabbitMQ.reset!` descarta todo o estado cacheado (conexão, canal, exchange), garantindo que a próxima tentativa parta de uma conexão limpa.

```ruby
def self.reset!
  @exchange = nil
  @channel&.close rescue nil
  @channel = nil
  @connection&.close rescue nil
  @connection = nil
end
```

### Exchange e routing keys

- **Exchange:** `doc_validator.events` (topic, durable)
- **Fila principal:** `doc_validator.main_queue` (durable, binding `document.#`)
- **Routing keys:**
  - `document.created`
  - `document.approved`
  - `document.rejected`

### Estrutura do payload

```json
{
  "event": "document.approved",
  "timestamp": "2026-04-05T15:45:40Z",
  "event_id": 42,
  "published_at": "2026-04-05T15:45:40Z",
  "data": {
    "document_id": 3,
    "document_type": "curriculum",
    "candidate_id": 1,
    "candidate_name": "João Silva",
    "company_id": 1,
    "actor_email": "admin@empresa.com",
    "reason": "Documento válido e legível"
  }
}
```

> Os campos `event_id` e `published_at` são adicionados pelo `EventPublisher` no momento da publicação e não estão presentes no payload armazenado no banco.

### Consumindo eventos em outras linguagens

Qualquer consumidor pode se inscrever no exchange usando o padrão `document.*` para receber todos os eventos, ou routing keys específicas para filtrar por tipo.

Exemplo em Node.js:
```javascript
channel.bindQueue(queue, 'doc_validator.events', 'document.*')
```

Exemplo em Python:
```python
channel.queue_bind(queue, 'doc_validator.events', 'document.*')
```

---

## Jobs e Agendamentos

### OutboxRelayJob

Publica eventos pendentes no RabbitMQ. Disparado de duas formas:

1. **Imediatamente** após cada operação via `OutboxRelayJob.perform_later`
2. **Periodicamente** via Solid Queue recurring (a cada 30 segundos) como fallback

O job trata erros por evento de forma isolada — uma falha em um evento não interrompe o processamento dos demais.

### Agendamentos (recurring.yml)

| Task | Frequência | O que faz |
|------|------------|-----------|
| `outbox_relay` | A cada 30 segundos | Publica OutboxEvents pendentes e reprocessa retries agendados |
| `outbox_cleanup` | Todo dia à meia-noite | Apaga OutboxEvents publicados há mais de 7 dias |
| `clear_solid_queue_finished_jobs` | A cada hora no minuto 12 | Limpa jobs finalizados do Solid Queue |

---

## Autenticação e Autorização

### Autenticação

Gerenciada pelo **Devise**. O fluxo padrão inclui login, logout e recuperação de senha via e-mail.

Configuração especial para Turbo: o `TurboFailureApp` no `config/initializers/devise.rb` garante que falhas de autenticação redirecionem corretamente em vez de tentar responder como Turbo Stream.

### Rate Limiting no Login

O endpoint de login possui proteção contra ataques de força bruta com dois limites independentes:

| Tipo | Limite | Janela | Comportamento ao exceder |
|------|--------|--------|--------------------------|
| Por IP | 5 tentativas | — | Redireciona com alerta "Muitas tentativas de login por este IP" |
| Por e-mail | 10 tentativas | — | Redireciona com alerta "Muitas tentativas para este e-mail" |

A verificação por e-mail é **case insensitive**. IPs e e-mails diferentes têm contadores independentes.

### Papéis de usuário

| Papel | Valor | Permissões |
|-------|-------|-----------|
| `admin` | 0 | Acesso total, incluindo aprovar e rejeitar documentos |
| `analyst` | 1 | Acesso de leitura, sem permissão para aprovação/rejeição |

As actions `approve`, `reject`, `confirm_approve` e `confirm_reject` do `ValidationDocumentsController` exigem o papel `admin` via `before_action :require_admin!`.

---

## Testes

### Estrutura

```
spec/
├── commands/
│   └── validation_documents/
│       ├── approve_spec.rb
│       ├── base_spec.rb
│       ├── create_spec.rb
│       └── reject_spec.rb
├── controllers/
│   ├── application_controller_spec.rb
│   ├── candidates_controller_spec.rb
│   └── validation_documents_controller_spec.rb
├── factories/
│   ├── candidates.rb
│   ├── companies.rb
│   ├── document_activities.rb
│   ├── outbox_events.rb
│   ├── users.rb
│   └── validation_documents.rb
├── jobs/
│   └── outbox_relay_job_spec.rb
├── models/
│   ├── candidate_spec.rb
│   ├── company_spec.rb
│   ├── document_activity_spec.rb
│   ├── outbox_event_spec.rb
│   ├── user_spec.rb
│   └── validation_document_spec.rb
├── repositories/
│   └── outbox_event_repository_spec.rb
├── requests/
│   ├── sessions_spec.rb
│   └── validation_documents/
│       └── reject_spec.rb
├── services/
│   └── event_publisher_spec.rb
└── support/
    ├── controller_testing.rb
    ├── devise.rb
    ├── factory_bot.rb
    ├── factory_bot_lint.rb
    ├── file_upload.rb
    └── rabbitmq_mock.rb
```

### Mock do RabbitMQ

O arquivo `spec/support/rabbitmq_mock.rb` impede que qualquer teste tente se conectar ao RabbitMQ real:

```ruby
RSpec.configure do |config|
  config.before(:each) do
    allow(Bunny).to receive(:new).and_return(double("Bunny::Session", start: true, create_channel: double("Channel")))
    allow(RabbitMQ).to receive(:setup_queues).and_return(true)
  end
end
```

Nos specs de `EventPublisher` e `OutboxRelayJob`, o `channel` também é mockado para suportar o `wait_for_confirms`:

```ruby
let(:channel) { instance_double(Bunny::Channel) }
before do
  allow(RabbitMQ).to receive(:channel).and_return(channel)
  allow(channel).to receive(:wait_for_confirms).and_return(true)
end
```

### Executando

```bash
# Todos os testes
docker compose exec -e RAILS_ENV=test web bundle exec rspec spec

# Com lint (Rubocop + Brakeman + Bundler Audit)
docker compose exec web env LINT=true bundle exec rspec

# Teste específico
docker compose exec -e RAILS_ENV=test web bundle exec rspec spec/jobs/outbox_relay_job_spec.rb
```

### Cobertura atual

- ~185 exemplos, 0 falhas
- Commands, controllers, jobs, models, repositories, requests e services cobertos
- System specs (Capybara) pendentes

---

## Infraestrutura

### Containers (docker-compose.yml)

| Serviço | Imagem | Porta | Descrição |
|---------|--------|-------|-----------|
| `web` | doc_validator-web | 3000 | Aplicação Rails |
| `worker` | doc_validator-worker | — | Solid Queue worker |
| `db` | postgres:16-alpine | 5433→5432 | PostgreSQL |
| `rabbitmq` | rabbitmq:3-management | 5672, 15672 | RabbitMQ com painel de gestão |
| `nginx` | nginx:alpine | 80, 443 | Proxy reverso com HTTPS |

### Nginx e HTTPS

O Nginx atua como proxy reverso na frente do Puma, terminando TLS e redirecionando automaticamente todo tráfego HTTP para HTTPS. O Rails roda internamente na porta 3000 sem expor essa porta diretamente ao host.

```
Cliente
  ↓ HTTPS :443
Nginx (termina TLS, proxy_pass)
  ↓ HTTP :3000
Rails (Puma)
```

#### Estrutura de arquivos

```
docker/
  nginx/
    nginx.conf        # Configuração do proxy reverso
  certs/
    localhost.pem     # Certificado (não versionado)
    localhost-key.pem # Chave privada (não versionado)
```

#### Geração de certificados locais com mkcert

Cada desenvolvedor deve gerar seus próprios certificados. Os arquivos **não devem ser versionados** — adicione `docker/certs/*` ao `.gitignore`.

**1. Instale as dependências**

```bash
sudo apt update
sudo apt install -y libnss3-tools curl
```

**2. Instale o mkcert**

```bash
curl -L https://github.com/FiloSottile/mkcert/releases/latest/download/mkcert-v1.4.4-linux-amd64 -o mkcert
chmod +x mkcert
sudo mv mkcert /usr/local/bin/
mkcert --version
```

**3. Instale a autoridade certificadora local (CA)**

```bash
mkcert -install
```

Esse passo faz o navegador confiar nos certificados gerados localmente. Deve ser executado uma única vez por máquina.

**4. Gere os certificados**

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

**5. Ajuste as permissões**

```bash
chmod 644 docker/certs/*
```

### Volumes persistentes

| Volume | O que armazena |
|--------|---------------|
| `postgres_data` | Dados do PostgreSQL |
| `rabbitmq_data` | Filas, exchanges e mensagens do RabbitMQ |
| `bundle_cache` | Gems instaladas |
| `storage` | Arquivos do Active Storage |

### Entrypoint (bin/docker-entrypoint.sh)

Na inicialização de cada container o entrypoint:

1. Remove o `server.pid` de execuções anteriores
2. Cria o banco se não existir (`db:create`)
3. Roda migrations pendentes (`db:migrate`)
4. Cria as tabelas do Solid Queue se não existirem (carrega `db/queue_schema.rb`)

### Comandos úteis

```bash
# Subir todos os serviços
docker compose up -d

# Derrubar e subir apenas o RabbitMQ (útil para testar retry)
docker compose stop rabbitmq
docker compose start rabbitmq

# Ver logs do Nginx
docker compose logs nginx --tail=50 -f

# Rodar migrations
docker compose exec web rails db:migrate

# Acessar o console Rails
docker compose exec web rails console

# Ver logs da aplicação
docker compose logs web --tail=50 -f

# Verificar estado dos OutboxEvents
# No console Rails:
# OutboxEvent.group(:status).count
# OutboxEvent.where(status: :failed).pluck(:id, :event_type, :retry_count)
```

---

## Considerações para Produção

### Variáveis de ambiente obrigatórias

```env
RAILS_ENV=production
DATABASE_URL=postgresql://user:pass@host:5432/doc_validator_production
RABBITMQ_HOST=host_do_rabbitmq
RABBITMQ_USER=usuario
RABBITMQ_PASSWORD=senha
RAILS_MASTER_KEY=chave_do_master_key
SECRET_KEY_BASE=chave_gerada_com_rails_secret
APP_HOST=seu_dominio.com
SMTP_HOST=smtp.provedor.com
SMTP_PORT=587
SMTP_DOMAIN=seu_dominio.com
SMTP_USER=usuario_smtp
SMTP_PASSWORD=senha_smtp
```

### Armazenamento de arquivos

Em produção o Active Storage deve ser configurado para usar um storage externo (S3, GCS) em vez do disco local. Atualiza o `config/storage.yml` e o `config/environments/production.rb`:

```ruby
config.active_storage.service = :amazon
```

### Segurança

- Rate limiting no login já implementado (por IP e por e-mail)
- Autorização por papel (`role`) já implementada para aprovação/rejeição via `require_admin!`
- HTTPS já configurado via Nginx — em produção, substituir os certificados mkcert por certificados válidos (Let's Encrypt ou emitidos por CA comercial)
- Revisar headers de segurança (CSP, HSTS)

### Performance

- Índices já presentes em `validation_documents` nas colunas `status` e `document_type`
- Monitorar o tamanho da tabela `outbox_events` e ajustar o intervalo de limpeza conforme volumetria
- Eventos com `status: failed` devem ser monitorados — considerar alertas quando o volume crescer
- Considerar cache de consultas frequentes com Solid Cache

### Monitoramento de eventos falhos

Em produção é recomendável configurar um alerta quando `OutboxEvent.failed.count` crescer acima de um threshold, indicando problemas persistentes na conexão com o RabbitMQ ou no payload dos eventos.

### Proxy reverso

O Nginx já está configurado no ambiente local. Em produção, o mesmo setup pode ser aproveitado substituindo os certificados mkcert por certificados válidos e ajustando o `nginx.conf` com o domínio real. Alternativas incluem Caddy (com renovação automática via Let's Encrypt nativa) e terminação TLS no load balancer do provedor de nuvem.