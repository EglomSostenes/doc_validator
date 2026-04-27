#!/bin/bash
# ==============================================================================
# setup-rails.sh — Doc-Validator · Rails
# Sobe: web · worker · nginx
# Pré-requisito: infra (Postgres, RabbitMQ, MinIO) já healthy.
#
# Pode ser chamado diretamente ou pelo setup.sh principal.
# ==============================================================================
set -euo pipefail

# ──────────────────────────────────────────────
# GUARD
# ──────────────────────────────────────────────
[[ "${RAILS_BOOTSTRAP_LOADED:-}" == "1" ]] && return 0 || true

# ──────────────────────────────────────────────
# LOCALIZAÇÃO
# ──────────────────────────────────────────────
RAILS_SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RAILS_COMPOSE_FILE="$RAILS_SCRIPT_DIR/rails-doc-validator/docker-compose-rails-infra.yml"
RAILS_DIR="$RAILS_SCRIPT_DIR/rails-doc-validator"
CERTS_DIR="$RAILS_DIR/docker/certs"

# ──────────────────────────────────────────────
# IMPORTA LIB COMPARTILHADA
# ──────────────────────────────────────────────
# shellcheck source=./lib/common.sh
source "$RAILS_SCRIPT_DIR/lib/common.sh"

# ──────────────────────────────────────────────
# CERTIFICADOS HTTPS (mkcert)
# ──────────────────────────────────────────────
setup_certificates() {
  log_section "Certificados HTTPS (mkcert)"

  # ── Instala mkcert se ausente ──────────────────────────────────────────────
  log_step "Verificando mkcert"

  if command -v mkcert &>/dev/null; then
    log_ok "mkcert já instalado: $(mkcert --version)"
  else
    log_info "mkcert não encontrado — instalando..."

    local arch os_name
    arch="$(uname -m)"
    os_name="$(uname -s)"

    if [[ "$os_name" == "Darwin" ]]; then
      log_step "macOS — instalando via Homebrew"
      command -v brew &>/dev/null \
        || die "Homebrew não encontrado. Instale em https://brew.sh ou instale mkcert manualmente."
      brew install mkcert nss
      log_ok "mkcert instalado via Homebrew"
    else
      log_step "Linux ($arch) — baixando binário"
      local binary_name
      case "$arch" in
        x86_64)  binary_name="mkcert-${MKCERT_VERSION}-linux-amd64" ;;
        aarch64) binary_name="mkcert-${MKCERT_VERSION}-linux-arm64" ;;
        armv7l)  binary_name="mkcert-${MKCERT_VERSION}-linux-arm"   ;;
        *) die "Arquitetura '$arch' não suportada. Instale mkcert manualmente: https://github.com/FiloSottile/mkcert" ;;
      esac

      local url="https://github.com/FiloSottile/mkcert/releases/download/${MKCERT_VERSION}/${binary_name}"
      local tmp; tmp="$(mktemp)"

      curl -fsSL "$url" -o "$tmp" \
        || { rm -f "$tmp"; die "Falha ao baixar mkcert de: $url"; }

      chmod +x "$tmp"
      sudo mv "$tmp" /usr/local/bin/mkcert
      log_ok "mkcert instalado em /usr/local/bin/mkcert"
    fi

    mkcert --version &>/dev/null \
      || die "mkcert instalado mas não responde. Verifique o PATH."
    log_ok "mkcert $(mkcert --version) — OK"
  fi

  # ── CA local ───────────────────────────────────────────────────────────────
  log_step "Instalando CA local"
  mkcert -install \
    || die "Falha ao instalar CA local. Tente 'mkcert -install' manualmente."
  log_ok "CA local instalada"

  # ── Verifica certificados existentes ──────────────────────────────────────
  log_step "Verificando certificados em $CERTS_DIR"

  if [[ -f "$CERTS_DIR/localhost.pem" && -f "$CERTS_DIR/localhost-key.pem" ]]; then
    log_ok "Certificados já existem — pulando geração"
    return 0
  fi

  # ── Gera certificados ──────────────────────────────────────────────────────
  log_step "Criando diretório $CERTS_DIR"
  mkdir -p "$CERTS_DIR"

  local nginx_conf="$RAILS_DIR/docker/nginx/nginx.conf"
  [[ -f "$nginx_conf" ]] \
    || log_warn "nginx.conf não encontrado em $nginx_conf — certifique-se de que ele existe."

  log_step "Gerando certificados (localhost + 127.0.0.1)"
  pushd "$CERTS_DIR" > /dev/null
  mkcert localhost 127.0.0.1 \
    || { popd > /dev/null; die "Falha ao gerar certificados."; }
  popd > /dev/null

  # ── Normaliza nomes ────────────────────────────────────────────────────────
  log_step "Normalizando nomes dos certificados"

  local pem key
  pem="$(ls "$CERTS_DIR"/localhost*.pem 2>/dev/null | grep -v '\-key\.pem' | head -1 || true)"
  key="$(ls "$CERTS_DIR"/localhost*-key.pem 2>/dev/null | head -1 || true)"

  [[ -n "$pem" && -n "$key" ]] \
    || die "Certificados não encontrados em $CERTS_DIR após geração. Conteúdo: $(ls "$CERTS_DIR" 2>/dev/null || echo 'vazio')"

  [[ "$(basename "$pem")" != "localhost.pem" ]]     && mv "$pem" "$CERTS_DIR/localhost.pem"     && log_info "Renomeado → localhost.pem"
  [[ "$(basename "$key")" != "localhost-key.pem" ]] && mv "$key" "$CERTS_DIR/localhost-key.pem" && log_info "Renomeado → localhost-key.pem"

  # ── Permissões ─────────────────────────────────────────────────────────────
  chmod 644 "$CERTS_DIR/localhost.pem"
  chmod 600 "$CERTS_DIR/localhost-key.pem"

  log_ok "Certificados prontos:"
  log_ok "  📄 $CERTS_DIR/localhost.pem"
  log_ok "  🔑 $CERTS_DIR/localhost-key.pem"
}

# ──────────────────────────────────────────────
# MAIN DO RAILS
# ──────────────────────────────────────────────
setup_rails() {
  local standalone=${1:-0}

  if [[ "$standalone" == "1" ]]; then
    _init_log
    log_banner "Rails" "web · worker · nginx"
    check_dependencies
    ensure_env "$RAILS_DIR" "rails-doc-validator"
    ensure_network

    log_warn "Modo standalone: assumindo que Postgres, RabbitMQ e MinIO já estão no ar."
    log_warn "Se não estiverem, execute setup-infra.sh primeiro."
  fi

  ensure_env "$RAILS_DIR" "rails-doc-validator"
  setup_certificates

  log_section "Rails (web · worker · nginx)"

  # ── Sobe o web primeiro para rodar migrations via runner ───────────────────
  log_step "Subindo container 'web'"
  docker compose -f "$RAILS_COMPOSE_FILE" up -d web 2>&1 | tee -a "$LOG_FILE"

  log_step "Aguardando Rails carregar ambiente e conectar ao DB"
  wait_for_rails_ready "$RAILS_COMPOSE_FILE"

  # ── Worker e Nginx dependem de web healthy ─────────────────────────────────
  log_step "Subindo worker e nginx"
  docker compose -f "$RAILS_COMPOSE_FILE" up -d worker nginx 2>&1 | tee -a "$LOG_FILE"

  log_step "Validando estabilidade do worker"
  wait_for_running "worker" "$RAILS_COMPOSE_FILE"

  log_step "Aguardando nginx (proxy reverso)"
  wait_for_healthy "nginx" "$RAILS_COMPOSE_FILE"

  # ── Seed ───────────────────────────────────────────────────────────────────
  log_step "Executando db:seed"
  if ! docker compose -f "$RAILS_COMPOSE_FILE" exec -T web rails db:seed 2>&1 | tee -a "$LOG_FILE"; then
    log_warn "db:seed reportou algo inesperado — verifique se é a primeira subida."
  else
    log_ok "db:seed concluído"
  fi

  log_ok "Rails operacional!"
  export RAILS_READY=1
}

# ──────────────────────────────────────────────
# EXECUÇÃO DIRETA
# ──────────────────────────────────────────────
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  RAILS_BOOTSTRAP_LOADED=1
  setup_rails 1
  echo ""
  log_ok "━━━  Rails no ar  ━━━"
  echo -e "  Nginx (HTTPS):  https://localhost"
  echo -e "  Rails (direto): http://localhost:3000"
fi

RAILS_BOOTSTRAP_LOADED=1
