#!/usr/bin/env bash
# Smoke post-deploy: health profundo (/api/health o path compatible) y, si hay base, esquema.
# Falla con 500, 503, desajuste de esquema, o sin Cache-Control: no-store cuando hay base.
# No imprime secretos ni cuerpos.
set -euo pipefail

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

BASE_URL="${PRODUCTION_URL:-${PRODUCTION_BASE_URL:-${BASE_URL:-}}}"
[[ -n "$BASE_URL" ]] || fail "falta PRODUCTION_URL o PRODUCTION_BASE_URL (dominio/alias de producción, sin secretos). No uses la URL única del deployment."
BASE_URL="${BASE_URL%/}"

# La URL única con hash (p. ej. app-<hash>-team.vercel.app) suele responder 302 a SSO.
host="${BASE_URL#https://}"
host="${host#http://}"
host="${host%%/*}"
if [[ "$host" =~ -[a-z0-9]{9}\.vercel\.app$ ]] || [[ "$host" =~ -[a-z0-9]{9}-[a-z0-9-]+\.vercel\.app$ ]]; then
  fail "PRODUCTION_URL es la URL única del deployment (SSO). Usa vars.PRODUCTION_BASE_URL o el alias de producción."
fi

# Default de plantilla nueva: /api/health. Productos con /health o /api/system/health
# ya consumidos definen HEALTH_PATH a ese path (mismo contrato profundo si hay base).
HEALTH_PATH="${HEALTH_PATH:-/api/health}"
SCHEMA_PATH="${SCHEMA_CHECK_PATH:-}"
HAS_DATABASE="${HAS_DATABASE:-}"

if [[ -z "$HAS_DATABASE" ]]; then
  if [[ -n "${DATABASE_URL_READONLY:-}" || -n "${DATABASE_URL:-}" ]]; then
    HAS_DATABASE=1
  else
    HAS_DATABASE=0
  fi
fi

check_url() {
  local path="$1"
  local url="${BASE_URL}${path}"
  local code
  local curl_args=(-sS -o /dev/null -w "%{http_code}" --max-time 30)
  if [[ -n "${SYSTEM_CHECK_SECRET:-}" ]]; then
    curl_args+=(-H "Authorization: Bearer ${SYSTEM_CHECK_SECRET}")
  fi
  code="$(curl "${curl_args[@]}" "$url")" || fail "no se pudo consultar ${path}"
  echo "smoke ${path} -> HTTP ${code}"
  case "$code" in
    500|503)
      fail "${path} respondió ${code}"
      ;;
  esac
  if [[ ! "$code" =~ ^2[0-9][0-9]$ ]]; then
    fail "${path} respondió ${code} (se esperaba 2xx)"
  fi
}

check_no_store() {
  local path="$1"
  local url="${BASE_URL}${path}"
  local headers
  local curl_args=(-sS -D - -o /dev/null --max-time 30)
  if [[ -n "${SYSTEM_CHECK_SECRET:-}" ]]; then
    curl_args+=(-H "Authorization: Bearer ${SYSTEM_CHECK_SECRET}")
  fi
  headers="$(curl "${curl_args[@]}" "$url")" || fail "no se pudieron leer headers de ${path}"
  if ! printf '%s\n' "$headers" | grep -qiE '^Cache-Control:.*no-store'; then
    fail "${path} no envía Cache-Control: no-store"
  fi
  echo "smoke ${path} -> Cache-Control no-store"
}

check_url "$HEALTH_PATH"

if [[ "$HAS_DATABASE" == "1" || "$HAS_DATABASE" == "true" ]]; then
  check_no_store "$HEALTH_PATH"
  if [[ -n "$SCHEMA_PATH" ]]; then
    check_url "$SCHEMA_PATH"
  else
    # El health profundo del producto debe fallar 503 si el esquema no alinea.
    echo "smoke esquema: cubierto por ${HEALTH_PATH} (definir SCHEMA_CHECK_PATH si hay endpoint propio)"
  fi
fi

echo "smoke OK"
