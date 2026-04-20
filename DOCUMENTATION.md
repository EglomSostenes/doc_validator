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
9. [Armazenamento de Arquivos](#armazenamento-de-arquivos)
10. [Testes](#testes)
11. [CI/CD](#cicd)
12. [Infraestrutura](#infraestrutura)
13. [Considerações para Produção](#considerações-para-produção)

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
│   └── outbox_relay/  # Handlers de falha desacoplados por tipo de erro
├── models/            # Entidades e regras de dados
├── repositories/      # Abstração de acesso a dados
├── services/          # Lógica de infraestrutura (publicação de eventos, health check)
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
                    ├── has_one_attached :file (Active Storage → MinIO)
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
| MinIO | — | Object storage S3-compatível (desenvolvimento) |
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
│  RabbitMQHealth.check!              │
│  busca outbox_events publishable    │
│  FOR UPDATE SKIP LOCKED (lote 100)  │
│  publica no RabbitMQ                │
│  aguarda publisher confirm          │
│  marca como published               │
│                                     │
└─────────────────────────────────────┘
```

### Controle de Concorrência

O `OutboxRelayJob` utiliza `SELECT FOR UPDATE SKIP LOCKED` para garantir que múltiplos workers não processem o mesmo evento simultaneamente. Cada evento é processado em sua própria transação individual, garantindo atomicidade entre o publish e o `update!`.

### Handlers de Falha

O tratamento de erros do `OutboxRelayJob` é desacoplado em classes dedicadas dentro de `app/jobs/outbox_relay/`:

```
app/jobs/outbox_relay/
├── failure_handler.rb        # interface base e factory (FailureHandler.for(error))
├── infrastructure_failure.rb # lógica de retry para erros de infra
└── business_failure.rb       # lógica de retry para erros de negócio
```

O `FailureHandler.for(error)` é o único ponto de decisão sobre qual handler aplicar — adicionar um novo tipo de falha no futuro é apenas criar uma nova subclasse.

### Infraestrutura de Filas

A infraestrutura de exchanges, filas e bindings **não é criada pela aplicação** em tempo de boot. Ela é provisionada explicitamente via rake task, a partir de um arquivo de definições versionado.

#### Arquivo de definições

`config/rabbitmq_definitions.json` descreve declarativamente toda a topologia do broker. Qualquer mudança na infraestrutura de mensageria passa por esse arquivo e por revisão de código.

#### Rake tasks

```bash
# Provisiona exchanges, filas e bindings e valida ao final
bin/rails rabbitmq:provision

# Verifica se a infraestrutura mínima está disponível
bin/rails rabbitmq:health
```

O provisionamento é idempotente — pode ser executado múltiplas vezes sem efeitos colaterais, desde que os parâmetros das filas não mudem. Em caso de mudança de argumentos (ex: alterar o TTL da retry queue), é necessário deletar a fila antes de reprovisionar, pois o RabbitMQ rejeita redeclarações com parâmetros conflitantes.

#### Fluxo de deploy recomendado

```bash
bin/rails rabbitmq:provision   # antes de subir a app
bin/rails server
```

#### Tabela de filas

| Fila | Tipo | Argumentos | Descrição |
|------|------|------------|-----------|
| `doc_validator.main_queue` | durable | `x-dead-letter-exchange`, `x-dead-letter-routing-key` | Fila principal, recebe todos os eventos `document.#` |
| `doc_validator.retry_queue` | durable | `x-message-ttl: 30s`, `x-dead-letter-*` | Aguarda TTL e devolve ao exchange principal |
| `doc_validator.dead_letter_queue` | durable | — | Mensagens que esgotaram tentativas no consumer |

- **Exchange:** `doc_validator.events` (topic, durable)
- **Routing keys:** `document.created`, `document.approved`, `document.rejected`

### Health Check de Infraestrutura

O módulo `RabbitMQHealth` (`app/services/rabbitmq_health.rb`) verifica se as filas críticas existem no broker usando **passive declare** — consulta sem tentar recriar.

```ruby
RabbitMQHealth::REQUIRED_QUEUES = %w[doc_validator.main_queue]
```

É utilizado em dois pontos:

**Boot da aplicação** — verifica e loga warnings sem abortar:

```ruby
Rails.application.config.to_prepare do
  next if Rails.env.test?
  status = ::RabbitMQHealth.check
  # loga erros se infraestrutura incompleta, não derruba o boot
end
```

**`OutboxRelayJob#perform`** — verifica antes de processar o batch e aborta com tratamento adequado se falhar:

```ruby
def perform
  RabbitMQHealth.check!  # levanta InfrastructureNotReady se falhar
  # ...
rescue RabbitMQHealth::InfrastructureNotReady => e
  # aplica InfrastructureFailure em todos os eventos pendentes do batch
end
```

Se o health check falhar por problema de conexão (não apenas fila ausente), o `RabbitMQ.reset!` é chamado automaticamente dentro do `RabbitMQHealth` antes de propagar o erro.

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

**Erros de infraestrutura** (RabbitMQ fora, timeout de conexão, fila ausente):

```ruby
INFRASTRUCTURE_RETRY_INTERVALS = [1.minute, 5.minutes, 15.minutes, 1.hour, 6.hours].freeze
MAX_INFRASTRUCTURE_RETRIES = 5
```

Os contadores são completamente independentes — erros de infraestrutura não afetam o `retry_count` de negócio e vice-versa.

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

### Reconexão Automática

O módulo `RabbitMQ` verifica a saúde da conexão **em cascata** antes de cada operação — se a conexão não está aberta, canal e exchange também são considerados inválidos e recriados do zero. Em caso de erro, `RabbitMQ.reset!` descarta todo o estado cacheado.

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

O job verifica a saúde da infraestrutura via `RabbitMQHealth.check!` antes de processar qualquer evento. Se o health check falhar, todos os eventos pendentes do batch são tratados pelo `OutboxRelay::InfrastructureFailure` sem que o `EventPublisher` seja chamado. Caso passe, processa eventos em lotes de 100 com `SKIP LOCKED` e delega o tratamento de erros para `OutboxRelay::FailureHandler.for(error)`, que instancia o handler correto conforme o tipo de exceção.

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

### Papéis de usuário

| Papel | Valor | Permissões |
|-------|-------|-----------|
| `admin` | 0 | Acesso total, incluindo aprovar e rejeitar documentos |
| `analyst` | 1 | Acesso de leitura, sem permissão para aprovação/rejeição |

---

## Armazenamento de Arquivos

O Active Storage é utilizado para upload e armazenamento de arquivos anexados aos `ValidationDocument`. A configuração de storage varia por ambiente.

### Desenvolvimento — MinIO

Em desenvolvimento, os arquivos são armazenados no **MinIO**, um object storage S3-compatível que roda como container Docker. Isso permite testar o fluxo completo de upload e download sem depender de serviços externos.

O Active Storage é configurado para usar o serviço `amazon` apontando para o endpoint local do MinIO:

```yaml
# config/storage.yml
minio:
  service: S3
  access_key_id: <%= ENV["MINIO_ACCESS_KEY"] %>
  secret_access_key: <%= ENV["MINIO_SECRET_KEY"] %>
  region: <%= ENV["MINIO_REGION"] %>
  bucket: <%= ENV["MINIO_BUCKET"] %>
  endpoint: <%= ENV["MINIO_ENDPOINT"] %>
  force_path_style: true
```

As variáveis de ambiente necessárias:

| Variável | Valor padrão (dev) | Descrição |
|----------|--------------------|-----------|
| `MINIO_ACCESS_KEY` | `minio` | Chave de acesso |
| `MINIO_SECRET_KEY` | `minio123` | Chave secreta |
| `MINIO_BUCKET` | `doc-validator` | Nome do bucket |
| `MINIO_ENDPOINT` | `http://minio:9000` | Endpoint da API S3 |
| `MINIO_REGION` | `us-east-1` | Região (qualquer valor é aceito pelo MinIO) |

O bucket deve existir antes do primeiro upload. Se não for criado automaticamente pelo seed, crie via console do MinIO em `http://localhost:9001`.

### Produção

Em produção, substitua o serviço MinIO por Amazon S3 ou equivalente, ajustando as variáveis de ambiente correspondentes e removendo `endpoint` e `force_path_style` da configuração.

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
├── integration/
│   └── rabbitmq/
│       ├── setup_spec.rb           # valida infraestrutura de filas via Management API
│       ├── event_publisher_spec.rb # valida fluxo producer → fila e formato do payload
│       └── health_spec.rb          # valida RabbitMQHealth contra broker real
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

O arquivo `spec/support/rabbitmq_mock.rb` impede que qualquer teste unitário tente se conectar ao RabbitMQ real. O mock é aplicado a todos os specs exceto os marcados com `:integration`:

```ruby
RSpec.configure do |config|
  config.before(:each) do |example|
    unless example.metadata[:integration]
      allow(Bunny).to receive(:new).and_return(
        double("Bunny::Session", start: true, create_channel: double("Channel", confirm_select: true, open?: true), open?: true)
      )
      allow(RabbitMQHealth).to receive(:check!).and_return(
        RabbitMQHealth::HealthStatus.new(healthy: true, details: {})
      )
    end
  end
end
```

O `RabbitMQHealth.check!` é mockado separadamente para que os specs do `OutboxRelayJob` possam testar o caminho feliz sem interferência do health check, e também sobrescrever o mock para testar o caminho de falha de infraestrutura.

### Testes de Integração

Os specs em `spec/integration/rabbitmq/` testam o contrato real com o broker. São marcados com `:integration` e **não rodam no CI padrão**. Requerem o `rabbitmq_test` rodando e provisionado — um container dedicado para testes, completamente isolado do broker de desenvolvimento:

```bash
# Subir o RabbitMQ de testes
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

O `setup_spec.rb` utiliza a **Management API HTTP** do RabbitMQ para inspecionar os argumentos das filas (TTL, dead letter), já que o passive declare do Bunny não retorna os argumentos no objeto Ruby.

### Isolamento entre ambientes

```
rabbitmq       → porta 5672  / 15672  → desenvolvimento
rabbitmq_test  → porta 5673  / 15673  → testes de integração
```

O `before(:each)` dos specs faz `.purge` na fila de testes sem risco de afetar mensagens do ambiente de desenvolvimento.

### Executando

```bash
# Todos os testes unitários (sem RabbitMQ real)
docker compose exec -e RAILS_ENV=test web bundle exec rspec \
  --exclude-pattern "spec/integration/**/*_spec.rb"

# Apenas os specs de jobs
docker compose exec -e RAILS_ENV=test web bundle exec rspec spec/jobs

# Testes de integração (requer rabbitmq_test provisionado)
docker compose exec \
  -e RAILS_ENV=test \
  -e INTEGRATION=true \
  -e RABBITMQ_HOST=rabbitmq_test \
  web bundle exec rspec spec/integration --tag integration
```

### Cobertura atual

- 271 exemplos unitários, 0 falhas
- 14 exemplos de integração, 0 falhas
- Commands, controllers, jobs, models, repositories, requests e services cobertos
- System specs (Capybara) pendentes

---

## CI/CD

### Pipeline atual (GitHub Actions)

O repositório possui um pipeline de CI configurado em `.github/workflows/ci.yml` com três jobs independentes.

```
push / pull_request
        ↓
   ┌────┴────┐
   │         │
 lint       test
   │         │
RuboCop    RSpec unitários
           (271 exemplos, sem RabbitMQ)

push na main / PR com label "integration"
        ↓
   integration
        │
   RSpec :integration
   (14 exemplos, RabbitMQ real via service)
```

O job `test` **não requer RabbitMQ** pois todo o broker é mockado nos specs unitários. O job `integration` sobe o RabbitMQ como service isolado do GitHub Actions, provisiona a infraestrutura e roda apenas specs marcados com `:integration`. É ativado automaticamente em pushes na `main` ou sob demanda em PRs com a label `integration`.

#### Secrets necessários

| Secret | Descrição |
|--------|-----------|
| `RAILS_MASTER_KEY` | Conteúdo do `config/master.key` |

Configure em: repositório → Settings → Secrets and variables → Actions.

---

## Infraestrutura

### Containers (docker-compose.yml)

| Serviço | Imagem | Porta | Descrição |
|---------|--------|-------|-----------|
| `web` | doc_validator-web | 3000 | Aplicação Rails |
| `worker` | doc_validator-worker | — | Solid Queue worker |
| `db` | postgres:16-alpine | 5433→5432 | PostgreSQL |
| `rabbitmq` | rabbitmq:3-management | 5672, 15672 | RabbitMQ de desenvolvimento |
| `rabbitmq_test` | rabbitmq:3-management | 5673, 15673 | RabbitMQ dedicado para testes de integração |
| `nginx` | nginx:alpine | 80, 443 | Proxy reverso com HTTPS |
| `minio` | minio/minio | 9000, 9001 | Object storage S3-compatível |

### Nginx e HTTPS

O Nginx atua como proxy reverso na frente do Puma, terminando TLS e redirecionando automaticamente todo tráfego HTTP para HTTPS.

```
Cliente
  ↓ HTTPS :443
Nginx (termina TLS, proxy_pass)
  ↓ HTTP :3000
Rails (Puma)
```

### MinIO

O MinIO expõe duas interfaces:

- **`:9000`** — API S3 (utilizada pelo Active Storage via `MINIO_ENDPOINT`)
- **`:9001`** — Console web para gerenciamento de buckets e objetos

O container persiste dados no volume `minio_data`. Para resetar o storage local, inclua `minio_data` no `docker compose down -v`.

### Volumes persistentes

| Volume | O que armazena |
|--------|---------------|
| `postgres_data` | Dados do PostgreSQL |
| `rabbitmq_data` | Filas, exchanges e mensagens do RabbitMQ de desenvolvimento |
| `rabbitmq_test_data` | Filas, exchanges e mensagens do RabbitMQ de testes |
| `bundle_cache` | Gems instaladas |
| `storage` | Arquivos do Active Storage (fallback local) |
| `minio_data` | Objetos armazenados no MinIO |

### Entrypoint (bin/docker-entrypoint.sh)

Na inicialização de cada container o entrypoint:

1. Remove o `server.pid` de execuções anteriores
2. Cria o banco se não existir (`db:create`)
3. Roda migrations pendentes (`db:migrate`)
4. Cria as tabelas do Solid Queue se não existirem

> O provisionamento do RabbitMQ (`rails rabbitmq:provision`) **não é executado automaticamente** pelo entrypoint — deve ser rodado explicitamente antes de subir a app ou após recriar os containers com `-v`.

### Comandos úteis

```bash
# Subir todos os serviços
docker compose up -d

# Provisionar infraestrutura do RabbitMQ de desenvolvimento (obrigatório após down -v)
docker compose exec web rails rabbitmq:provision

# Provisionar infraestrutura do RabbitMQ de testes
docker compose exec \
  -e RAILS_ENV=test \
  -e RABBITMQ_HOST=rabbitmq_test \
  web bin/rails rabbitmq:provision

# Verificar saúde das filas
docker compose exec web rails rabbitmq:health

# Derrubar tudo e recriar volumes (ambiente limpo)
docker compose down -v && docker compose build --no-cache && docker compose up -d

# Ver logs da aplicação
docker compose logs web --tail=50 -f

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
# S3 (substitui MinIO em produção)
MINIO_ACCESS_KEY=sua_access_key_s3
MINIO_SECRET_KEY=sua_secret_key_s3
MINIO_BUCKET=nome_do_bucket
MINIO_REGION=us-east-1
# MINIO_ENDPOINT não deve ser definido em produção (usa o endpoint padrão da AWS)
```

### Armazenamento de arquivos

Em produção remova `endpoint` e `force_path_style` da configuração do storage e aponte para o bucket S3 real. O MinIO é exclusivo do ambiente de desenvolvimento.

### Provisionamento do RabbitMQ

Em produção, execute o provisionamento antes de qualquer deploy que altere a topologia de filas:

```bash
bin/rails rabbitmq:provision
```

Monitore `OutboxEvent.failed.group(:failure_reason).count` — crescimento em `infrastructure` indica problema persistente de conexão com o broker; crescimento em `business` indica problema de código (payload ou routing key).

### Segurança

- Rate limiting no login já implementado (por IP e por e-mail)
- Autorização por papel (`role`) já implementada via `require_admin!`
- HTTPS já configurado via Nginx — em produção, substituir certificados mkcert por certificados válidos (Let's Encrypt ou CA comercial)
- Revisar headers de segurança (CSP, HSTS)
