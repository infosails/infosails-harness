#!/usr/bin/env bash
# Smoke post-deploy: health/system y, si hay base, alineación de esquema.
# Falla con 500, 503 o desajuste de esquema. No imprime secretos ni cuerpos.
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

HEALTH_PATH="${HEALTH_PATH:-/api/system/health}"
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

check_url "$HEALTH_PATH"

if [[ "$HAS_DATABASE" == "1" || "$HAS_DATABASE" == "true" ]]; then
  if [[ -n "$SCHEMA_PATH" ]]; then
    check_url "$SCHEMA_PATH"
  else
    # El health/system del producto debe fallar 503 si el esquema no alinea.
    echo "smoke esquema: cubierto por ${HEALTH_PATH} (definir SCHEMA_CHECK_PATH si hay endpoint propio)"
  fi
fi

echo "smoke OK"
