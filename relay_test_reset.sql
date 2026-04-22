-- relay_test_reset.sql
--
-- Executar APÓS derrubar web/worker e ANTES de subir o relay Go.
-- Garante que todos os eventos estejam em estado limpo para o relay processar.
--
-- Uso:
--   docker exec -it <container_postgres> psql -U doc_validator -d doc_validator_development -f relay_test_reset.sql
-- ou conectando direto:
--   psql postgresql://doc_validator:senha123@localhost:5433/doc_validator_development -f relay_test_reset.sql

-- ── Situação antes ────────────────────────────────────────────────────────────
\echo ''
\echo '==> Estado ANTES do reset:'
SELECT
  id,
  event_type,
  status,
  retry_count,
  retry_after,
  infrastructure_retry_count,
  infrastructure_retry_after,
  failure_reason,
  created_at
FROM outbox_events
ORDER BY id;

-- ── Reset ─────────────────────────────────────────────────────────────────────
\echo ''
\echo '==> Aplicando reset...'

UPDATE outbox_events
SET
  status                     = 0,        -- pending
  retry_count                = 0,
  retry_after                = NULL,
  infrastructure_retry_count = 0,
  infrastructure_retry_after = NULL,
  failure_reason             = NULL,
  updated_at                 = NOW()
WHERE
  -- reseta qualquer status: pending, failed, processing (stuck), published
  -- ajuste o WHERE se quiser preservar os já publicados:
  -- status != 1
  status IN (0, 2, 3);                   -- pending, failed, processing

-- ── Situação depois ───────────────────────────────────────────────────────────
\echo ''
\echo '==> Estado APÓS o reset:'
SELECT
  id,
  event_type,
  status,
  retry_count,
  retry_after,
  infrastructure_retry_count,
  infrastructure_retry_after,
  failure_reason,
  created_at
FROM outbox_events
ORDER BY id;

\echo ''
\echo '==> Pronto! Suba o relay Go agora: docker compose up --build'
\echo ''
