# Guía de configuración: Bot de Telegram + Recordatorios (Study & Habit)

Tu app ahora soporta un bot privado de **Telegram en ambos sentidos**:
- **Comandos + botones interactivos:** `/hoy`, `/habitos`, `/semana`, `/notas`, `/recordatorios`, `/recordar`, `/entregable`, `/vincular`.
- **Lenguaje natural con Gemini (opcional y gratis):** ej. *"Tomé 2 vasos de agua"*, *"Recuérdame pagar la matrícula mañana a las 10am"*, *"Agregar tarea Ensayo 2 en Cálculo para el viernes"*.
- **Recordatorios automáticos:** resumen matutino, alertas de entregables próximos (`7 d`, `3 d`, `1 d`, `Hoy`), recordatorio nocturno solo de hábitos pendientes y recordatorios libres con fecha/hora exacta.

---

## Paso 1: Actualizar la base de datos en Supabase
Ejecuta el contenido completo de `supabase_schema.sql` en el **SQL Editor** de tu proyecto (`fgjwrxxyvsixpjipsabk`). Es idempotente y **no borra ninguno de tus datos actuales**.

## Paso 2: Crear tu bot en Telegram (1 minuto)
1. En Telegram busca **`@BotFather`**.
2. Envía `/newbot`, ponle un nombre (ej. `Mi Study & Habit`) y un usuario terminado en `bot` (ej. `mi_study_habit_bot`).
3. Copia el **HTTP API Token** que te devuelve (`TELEGRAM_BOT_TOKEN`).

## Paso 3 (Opcional, gratis): Obtener API key de Gemini para texto libre
1. Entra a https://aistudio.google.com/apikey.
2. Pulsa **Create API key** y copia la clave (`GEMINI_API_KEY`).
   *(Si la omites, los comandos y botones `/hoy`, `/habitos`, `/recordar`, `+1 agua`, etc. seguirán funcionando al 100%).*

## Paso 4: Desplegar las Edge Functions en Supabase
Desde la Terminal de tu Mac:
```bash
cd "/Users/salgadojeancarlo/Downloads/App Organizadora /study_habit_app"
./scripts/setup_telegram_bot.sh
```
El script se encarga automáticamente de:
- Guardar tus secrets (`TELEGRAM_BOT_TOKEN`, `GEMINI_API_KEY`, `TELEGRAM_WEBHOOK_SECRET`, `CRON_SECRET`).
- Desplegar `telegram-webhook` y `telegram-reminders`.
- Configurar el webhook y el menú de comandos en Telegram.
- Imprimir el bloque SQL de `pg_cron` listo para pegar en el **SQL Editor** de Supabase (corre cada 15 min y además mantiene activo tu proyecto gratuito de Supabase).

## Paso 5: Vincular tu cuenta desde la app
1. Abre **Study & Habit** en tu iPhone (o Mac) con el nuevo `.ipa`.
2. Toca el ícono de **campana** (arriba o en el botón `Telegram` del Dashboard).
3. Entra a **Bot Telegram** → **Generar código de vinculación** → **Copiar**.
4. Envía ese `/vincular XXXXXX` a tu bot en Telegram. ¡Listo!
