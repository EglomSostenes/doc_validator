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
10. [CI/CD](#cicd)
11. [Infraestrutura](#infraestrutura)
12. [Considerações para Produção](#considerações-para-produção)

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
  ├── document.lock!                     → lock pessimista para evitar race condition
  ├── document.approve!                  → valida transição e atualiza status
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
  ├── document.lock!                     → lock pessimista para evitar race condition
  ├── document.reject!(reason)           → valida transição, exige motivo, atualiza status
  ├── log_activity(action: :rejected)   → cria DocumentActivity
  └── OutboxEventRepository.record(...)  → cria OutboxEvent (pending)
        ↓
::OutboxRelayJob.perform_later
        ↓
Redirect para listagem com alert
```

### Regras de transição de status

As transições de status vivem no modelo `ValidationDocument`, garantindo que qualquer caminho que chame `approve!` ou `reject!` obedeça as mesmas regras.

```
pending → approved   ✅ permitido via document.approve!
pending → rejected   ✅ permitido via document.reject!(reason)
approved → rejected  ❌ InvalidTransitionError
rejected → approved  ❌ InvalidTransitionError
approved → approved  ❌ InvalidTransitionError
rejected → rejected  ❌ InvalidTransitionError
```

**`document.approve!`** — levanta `InvalidTransitionError` se o documento não estiver pendente.

**`document.reject!(reason)`** — levanta `InvalidTransitionError` se não estiver pendente; levanta `MissingReasonError` se o motivo estiver em branco.

Os erros estão definidos em arquivos individuais seguindo a convenção do Zeitwerk:

```
app/commands/validation_documents/
├── invalid_transition_error.rb   → ValidationDocuments::InvalidTransitionError
└── missing_reason_error.rb       → ValidationDocuments::MissingReasonError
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
│  FOR UPDATE SKIP LOCKED (lote 100)  │
│  publica no RabbitMQ                │
│  aguarda publisher confirm          │
│  marca como published               │
│                                     │
└─────────────────────────────────────┘
```

### Controle de Concorrência

O `OutboxRelayJob` utiliza `SELECT FOR UPDATE SKIP LOCKED` para garantir que múltiplos workers não processem o mesmo evento simultaneamente. Cada evento é processado em sua própria transação individual, garantindo atomicidade entre o publish e o `update!`:

```ruby
OutboxEvent.publishable
           .limit(BATCH_SIZE)        # 100 eventos por lote
           .lock("FOR UPDATE SKIP LOCKED")
           .each do |event|
  ActiveRecord::Base.transaction do
    event.lock!                      # re-adquire o lock na transação
    EventPublisher.publish(event)
    event.update!(status: :published, published_at: Time.current)
  end
end
```

Dois workers simultâneos processam lotes diferentes sem conflito:

```
Worker A                          Worker B
   |                                 |
   |-- SELECT ... SKIP LOCKED        |-- SELECT ... SKIP LOCKED
   |   pega eventos [1, 2, 3]        |   pega eventos [4, 5, 6]
   |                                 |
   |   publica e atualiza 1, 2, 3    |   publica e atualiza 4, 5, 6
   |                                 |
   |-- COMMIT                        |-- COMMIT
```

### Resiliência e Retry com Backoff Escalonado

O sistema implementa políticas de retry automático separadas por **tipo de falha**, evitando que erros de infraestrutura (RabbitMQ fora) misturem seus contadores com erros de negócio (payload inválido, routing key incorreta).

#### Campos de controle na tabela `outbox_events`

| Campo | Tipo | Descrição |
|-------|------|-----------|
| `status` | integer (enum) | `pending`, `published`, `failed` |
| `retry_count` | integer (default: 0) | Tentativas por erro de negócio |
| `retry_after` | datetime (nullable) | Próximo retry de negócio |
| `infrastructure_retry_count` | integer (default: 0) | Tentativas por erro de infra |
| `infrastructure_retry_after` | datetime (nullable) | Próximo retry de infra |
| `failure_reason` | string (enum) | `business` ou `infrastructure` |
| `published_at` | datetime (nullable) | Momento da publicação confirmada |

#### Intervalos de retry por tipo

**Erros de negócio** (payload inválido, routing key incorreta):

```ruby
RETRY_INTERVALS = [1.minute, 3.minutes, 5.minutes, 30.minutes, 1.hour].freeze
MAX_RETRIES = 5
```

| Tentativa | Intervalo |
|-----------|-----------|
| 1ª falha  | 1 minuto  |
| 2ª falha  | 3 minutos |
| 3ª falha  | 5 minutos |
| 4ª falha  | 30 minutos |
| 5ª falha  | `failed`  |

**Erros de infraestrutura** (RabbitMQ fora, timeout de conexão):

```ruby
INFRASTRUCTURE_RETRY_INTERVALS = [1.minute, 5.minutes, 15.minutes, 1.hour, 6.hours].freeze
MAX_INFRASTRUCTURE_RETRIES = 5
```

| Tentativa | Intervalo  |
|-----------|------------|
| 1ª falha  | 1 minuto   |
| 2ª falha  | 5 minutos  |
| 3ª falha  | 15 minutos |
| 4ª falha  | 1 hora     |
| 5ª falha  | `failed`   |

Os contadores são completamente independentes — erros de infraestrutura não afetam o `retry_count` de negócio e vice-versa.

#### Ciclo de vida de um evento com falha de infraestrutura

```
pending → infra fail → infrastructure_retry_count=1, infrastructure_retry_after=+1min,  status=pending
pending → infra fail → infrastructure_retry_count=2, infrastructure_retry_after=+5min,  status=pending
...
pending → infra fail → infrastructure_retry_count=5,                                    status=failed
```

#### Classificação de erros no EventPublisher

```ruby
INFRASTRUCTURE_ERRORS = [
  Bunny::ConnectionClosedError,
  Bunny::TCPConnectionFailed,
  Bunny::NetworkFailure,
  Bunny::ChannelAlreadyClosed
].freeze

InfrastructureError = Class.new(StandardError)
```

Erros listados em `INFRASTRUCTURE_ERRORS` e falha no `wait_for_confirms` são promovidos para `InfrastructureError`. Qualquer outro erro é tratado como erro de negócio. Em ambos os casos, `RabbitMQ.reset!` é chamado para limpar o estado cacheado antes de propagar a exceção.

#### Scope publishable

```ruby
scope :publishable, -> {
  where(status: :pending)
    .where("retry_after IS NULL OR retry_after <= ?", Time.current)
    .where("infrastructure_retry_after IS NULL OR infrastructure_retry_after <= ?", Time.current)
    .order(created_at: :asc)
}
```

### Publisher Confirms

O `EventPublisher` utiliza **publisher confirms** do RabbitMQ para garantir que a mensagem foi realmente recebida pelo broker antes de marcar o evento como `published`. Caso o broker não confirme a entrega, `InfrastructureError` é levantado e o retry de infraestrutura é acionado.

```ruby
raise InfrastructureError, "RabbitMQ não confirmou a entrega da mensagem" unless RabbitMQ.channel.wait_for_confirms
```

### Reconexão Automática

O módulo `RabbitMQ` verifica a saúde da conexão **em cascata** antes de cada operação — se a conexão não está aberta, canal e exchange também são considerados inválidos e recriados do zero:

```ruby
def self.channel
  @channel = nil unless @connection&.open? && @channel&.open?
  @channel ||= connection.create_channel.tap(&:confirm_select)
end

def self.exchange
  @exchange = nil unless @connection&.open? && @channel&.open?
  @exchange ||= channel.topic(config[:exchange], durable: true)
end
```

Em caso de erro, `RabbitMQ.reset!` descarta todo o estado cacheado:

```ruby
def self.reset!
  @exchange = nil
  @channel&.close rescue nil
  @channel = nil
  @connection&.close rescue nil
  @connection = nil
end
```

### Infraestrutura de filas

| Fila | Tipo | Argumentos | Descrição |
|------|------|------------|-----------|
| `doc_validator.main_queue` | durable | `x-dead-letter-exchange`, `x-dead-letter-routing-key` | Fila principal, recebe todos os eventos `document.#` |
| `doc_validator.retry_queue` | durable | `x-message-ttl: 30s`, `x-dead-letter-*` | Aguarda TTL e devolve ao exchange principal |
| `doc_validator.dead_letter_queue` | durable | — | Mensagens que esgotaram tentativas no consumer |

- **Exchange:** `doc_validator.events` (topic, durable)
- **Routing keys:** `document.created`, `document.approved`, `document.rejected`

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

O job processa eventos em lotes de 100 com `SKIP LOCKED`, trata erros por evento de forma isolada e classifica falhas em `infrastructure` ou `business` para aplicar a política de retry correta.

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

| Tipo | Limite | Comportamento ao exceder |
|------|--------|--------------------------|
| Por IP | 5 tentativas | Redireciona com alerta "Muitas tentativas de login por este IP" |
| Por e-mail | 10 tentativas | Redireciona com alerta "Muitas tentativas para este e-mail" |

A verificação por e-mail é **case insensitive**.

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

# Teste específico
docker compose exec -e RAILS_ENV=test web bundle exec rspec spec/jobs/outbox_relay_job_spec.rb
```

### Cobertura atual

- ~260 exemplos, 0 falhas
- Commands, controllers, jobs, models, repositories, requests e services cobertos
- System specs (Capybara) pendentes

---

## CI/CD

### Pipeline atual (GitHub Actions)

O repositório possui um pipeline de CI configurado em `.github/workflows/ci.yml` com dois jobs independentes que rodam a cada push na `main` e em pull requests.

```
push / pull_request
        ↓
   ┌────┴────┐
   │         │
 lint       test
   │         │
RuboCop    RSpec
           (260 exemplos)
```

#### Job: lint

Roda o RuboCop para garantir consistência de estilo:

```yaml
lint:
  runs-on: ubuntu-latest
  steps:
    - uses: actions/checkout@v4
    - uses: ruby/setup-ruby@v1
      with:
        ruby-version: 3.4.2
        bundler-cache: true
    - name: RuboCop
      run: bin/rubocop -f github
```

#### Job: test

Sobe o PostgreSQL como serviço, prepara o banco e roda o RSpec. O RabbitMQ **não é necessário** pois é completamente mockado nos specs:

```yaml
test:
  runs-on: ubuntu-latest
  services:
    postgres:
      image: postgres:16-alpine
      env:
        POSTGRES_USER: postgres
        POSTGRES_PASSWORD: postgres
      ports:
        - 5432:5432
  steps:
    - name: RSpec
      env:
        RAILS_ENV: test
        DATABASE_URL: postgres://postgres:postgres@localhost:5432
        RAILS_MASTER_KEY: ${{ secrets.RAILS_MASTER_KEY }}
      run: |
        bin/rails db:test:prepare
        bundle exec rspec
```

#### Secrets necessários

| Secret | Descrição |
|--------|-----------|
| `RAILS_MASTER_KEY` | Conteúdo do `config/master.key` |

Configure em: repositório → Settings → Secrets and variables → Actions.

### Expansão futura (CD)

Quando houver ambiente de homologação (ex: EC2), o pipeline pode ser expandido com um job de deploy que roda após o `test` passar, somente na branch `homolog`:

```
branch homolog → lint + test → deploy via SSH → EC2
branch main    → lint + test → deploy (produção, quando necessário)
```

Para ambientes com escala (múltiplas instâncias, load balancer), o fluxo muda para build de imagem Docker + push para registry (ECR) + atualização do serviço no ECS, com rolling deploy automático gerenciado pelo orquestrador.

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

O Nginx atua como proxy reverso na frente do Puma, terminando TLS e redirecionando automaticamente todo tráfego HTTP para HTTPS.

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

```bash
# Instalar dependências
sudo apt update && sudo apt install -y libnss3-tools curl

# Instalar mkcert
curl -L https://github.com/FiloSottile/mkcert/releases/latest/download/mkcert-v1.4.4-linux-amd64 -o mkcert
chmod +x mkcert && sudo mv mkcert /usr/local/bin/

# Instalar CA local (uma vez por máquina)
mkcert -install

# Gerar certificados
mkdir -p docker/certs && cd docker/certs
mkcert localhost 127.0.0.1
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
4. Cria as tabelas do Solid Queue se não existirem

### Comandos úteis

```bash
# Subir todos os serviços
docker compose up -d

# Derrubar tudo e recriar volumes (ambiente limpo)
docker compose down -v && docker compose build && docker compose up

# Derrubar e subir apenas o RabbitMQ (útil para testar retry de infra)
docker compose stop rabbitmq
docker compose start rabbitmq

# Ver logs da aplicação
docker compose logs web --tail=50 -f

# Rodar migrations
docker compose exec web rails db:migrate

# Acessar o console Rails
docker compose exec web rails console

# Verificar estado dos OutboxEvents
OutboxEvent.group(:status).count
OutboxEvent.group(:failure_reason).count
OutboxEvent.where(status: :failed).pluck(:id, :event_type, :retry_count, :infrastructure_retry_count, :failure_reason)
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

Em produção o Active Storage deve ser configurado para usar um storage externo (S3, GCS) em vez do disco local:

```ruby
# config/environments/production.rb
config.active_storage.service = :amazon
```

### Segurança

- Rate limiting no login já implementado (por IP e por e-mail)
- Autorização por papel (`role`) já implementada via `require_admin!`
- HTTPS já configurado via Nginx — em produção, substituir certificados mkcert por certificados válidos (Let's Encrypt ou CA comercial)
- Revisar headers de segurança (CSP, HSTS)

### Performance

- Índices presentes em `validation_documents` nas colunas `status` e `document_type`
- Monitorar tamanho da tabela `outbox_events` — o cleanup diário remove eventos publicados há mais de 7 dias
- Eventos com `status: failed` e `failure_reason: infrastructure` indicam problemas persistentes de conexão com o RabbitMQ — configurar alertas quando o volume crescer

### Monitoramento de eventos falhos

```ruby
# Falhas por tipo
OutboxEvent.failed.group(:failure_reason).count
# => {"infrastructure" => 3, "business" => 1}

# Eventos de infra que esgotaram tentativas
OutboxEvent.failed.where(failure_reason: :infrastructure).count
```

Em produção é recomendável configurar um alerta quando `OutboxEvent.failed.count` crescer acima de um threshold, diferenciando falhas de infraestrutura (problema operacional — RabbitMQ) de falhas de negócio (problema de código — payload ou routing key).

### Proxy reverso

O Nginx já está configurado no ambiente local. Em produção, substituir os certificados mkcert por certificados válidos e ajustar o `nginx.conf` com o domínio real. Alternativas incluem Caddy (renovação automática via Let's Encrypt nativa) e terminação TLS no load balancer do provedor de nuvem.
