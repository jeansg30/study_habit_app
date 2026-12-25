#!/usr/bin/env bash
set -euo pipefail

PROJECT_REF="fgjwrxxyvsixpjipsabk"
SUPABASE_URL="https://${PROJECT_REF}.supabase.co"
WEBHOOK_URL="${SUPABASE_URL}/functions/v1/telegram-webhook"
REMINDERS_URL="${SUPABASE_URL}/functions/v1/telegram-reminders"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${APP_DIR}"

echo "=================================================="
echo " Configurador del Bot de Telegram (Study & Habit)"
echo "=================================================="
echo ""

if [ -z "${TELEGRAM_BOT_TOKEN:-}" ]; then
  read -r -p "Pega tu TELEGRAM_BOT_TOKEN (de @BotFather): " TELEGRAM_BOT_TOKEN
fi
if [ -z "${TELEGRAM_BOT_TOKEN}" ]; then
  echo "❌ TELEGRAM_BOT_TOKEN es obligatorio."
  exit 1
fi

if [ -z "${GEMINI_API_KEY:-}" ]; then
  read -r -p "Pega tu GEMINI_API_KEY (opcional, Enter para omitir): " GEMINI_API_KEY || true
fi

TELEGRAM_WEBHOOK_SECRET="${TELEGRAM_WEBHOOK_SECRET:-$(openssl rand -hex 24)}"
CRON_SECRET="${CRON_SECRET:-$(openssl rand -hex 24)}"

echo ""
echo "1) Verificando sesión en Supabase CLI..."
if ! npx --yes supabase projects list >/dev/null 2>&1; then
  echo "   Iniciando sesión en Supabase..."
  npx --yes supabase login
fi

echo "2) Vinculando proyecto ${PROJECT_REF}..."
npx --yes supabase link --project-ref "${PROJECT_REF}"

echo "3) Guardando secrets en Supabase Edge Functions..."
SECRETS=(
  "TELEGRAM_BOT_TOKEN=${TELEGRAM_BOT_TOKEN}"
  "TELEGRAM_WEBHOOK_SECRET=${TELEGRAM_WEBHOOK_SECRET}"
  "CRON_SECRET=${CRON_SECRET}"
)
if [ -n "${GEMINI_API_KEY:-}" ]; then
  SECRETS+=("GEMINI_API_KEY=${GEMINI_API_KEY}")
fi
npx --yes supabase secrets set "${SECRETS[@]}"

echo "4) Desplegando Edge Functions..."
npx --yes supabase functions deploy telegram-webhook --no-verify-jwt
npx --yes supabase functions deploy telegram-reminders --no-verify-jwt

echo "5) Configurando webhook y comandos en Telegram..."
curl -sS -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/setWebhook" \
  -H "Content-Type: application/json" \
  -d "{\"url\":\"${WEBHOOK_URL}\",\"secret_token\":\"${TELEGRAM_WEBHOOK_SECRET}\",\"allowed_updates\":[\"message\",\"callback_query\"]}"
echo ""

curl -sS -X POST "https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}/setMyCommands" \
  -H "Content-Type: application/json" \
  -d '{"commands":[
    {"command":"hoy","description":"Resumen de hoy con botones"},
    {"command":"habitos","description":"Ver y sumar hábitos de hoy"},
    {"command":"semana","description":"Entregables y recordatorios (7 días)"},
    {"command":"notas","description":"Promedio y nota acumulada por curso"},
    {"command":"recordatorios","description":"Recordatorios pendientes"},
    {"command":"recordar","description":"Nuevo recordatorio con fecha/hora"},
    {"command":"entregable","description":"Nuevo entregable en un curso"},
    {"command":"vincular","description":"Vincular con código de la app"},
    {"command":"ayuda","description":"Mostrar guía rápida"}
  ]}'
echo ""

echo ""
echo "=================================================="
echo " ✅ ¡Bot desplegado! Último paso (SQL en Supabase)"
echo "=================================================="
echo "Copia y ejecuta ESTE bloque en tu SQL Editor de Supabase para activar"
echo "los recordatorios automáticos cada 15 minutos:"
echo ""
cat <<SQL
CREATE EXTENSION IF NOT EXISTS pg_cron;
CREATE EXTENSION IF NOT EXISTS pg_net;

SELECT cron.unschedule('study-habit-telegram-reminders')
WHERE EXISTS (
  SELECT 1 FROM cron.job WHERE jobname = 'study-habit-telegram-reminders'
);

SELECT cron.schedule(
  'study-habit-telegram-reminders',
  '*/15 * * * *',
  \$\$
  SELECT net.http_post(
    url := '${REMINDERS_URL}',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', '${CRON_SECRET}'
    ),
    body := '{}'::jsonb
  );
  \$\$
);
SQL
echo ""
echo "Luego abre tu app Study & Habit → ícono de campana → Generar código"
echo "y envíaselo a tu bot con: /vincular TU_CODIGO"
