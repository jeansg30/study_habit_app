import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

import {
  buildHabitsView,
  buildTodayView,
  CourseRow,
  DeliverableRow,
  escapeHtml,
  formatTimeLocal,
  getLocalParts,
  HabitRow,
  parseTimeToMinutes,
  ReminderRow,
  sendMessage,
} from "../_shared/telegram.ts";

const BOT_TOKEN = Deno.env.get("TELEGRAM_BOT_TOKEN") ?? "";
const CRON_SECRET = Deno.env.get("CRON_SECRET") ?? "";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);

interface TelegramLinkRow {
  user_id: string;
  telegram_chat_id: number;
  timezone: string;
  morning_time: string;
  evening_time: string;
  deliverable_alert_days: number[];
  last_morning_sent_date: string | null;
  last_evening_sent_date: string | null;
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST" && req.method !== "GET") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  if (CRON_SECRET) {
    const provided = req.headers.get("x-cron-secret") ?? "";
    if (provided !== CRON_SECRET) {
      return new Response("Unauthorized", { status: 401 });
    }
  }

  const now = new Date();
  const nowUtcIso = now.toISOString();

  const { data: linksData, error: linksError } = await supabase
    .from("telegram_links")
    .select("*")
    .not("telegram_chat_id", "is", null)
    .eq("is_enabled", true);

  if (linksError) {
    return new Response(
      JSON.stringify({ ok: false, error: linksError.message }),
      { status: 500, headers: { "Content-Type": "application/json" } },
    );
  }

  const links = (linksData ?? []) as TelegramLinkRow[];
  let remindersSent = 0;
  let morningsSent = 0;
  let eveningsSent = 0;

  for (const link of links) {
    const tz = link.timezone || "America/Costa_Rica";
    const localNow = getLocalParts(now, tz);
    const chatId = link.telegram_chat_id;

    // 1. Enviar recordatorios libres cuya hora ya llegó
    const { data: dueRemData } = await supabase
      .from("reminders")
      .select("id,title,notes,remind_at,is_completed,sent_at")
      .eq("user_id", link.user_id)
      .eq("is_completed", false)
      .is("sent_at", null)
      .lte("remind_at", nowUtcIso)
      .order("remind_at");

    const dueReminders = (dueRemData ?? []) as ReminderRow[];
    for (const r of dueReminders) {
      const noteLine = r.notes.trim() ? `\n${escapeHtml(r.notes.trim())}` : "";
      await sendMessage(
        BOT_TOKEN,
        chatId,
        `⏰ <b>Recordatorio</b>\n• <b>${escapeHtml(r.title)}</b>${noteLine}\n🕒 ${formatTimeLocal(r.remind_at, tz)}`,
        {
          inline_keyboard: [
            [{ text: "✅ Marcar hecho", callback_data: `rem:done:${r.id}` }],
          ],
        },
      );
      await supabase
        .from("reminders")
        .update({ sent_at: nowUtcIso })
        .eq("id", r.id);
      remindersSent++;
    }

    const morningTarget = parseTimeToMinutes(link.morning_time || "08:00");
    const eveningTarget = parseTimeToMinutes(link.evening_time || "20:30");

    const shouldSendMorning =
      link.last_morning_sent_date !== localNow.isoDate &&
      localNow.minutesOfDay >= morningTarget &&
      localNow.minutesOfDay <= morningTarget + 90;

    const shouldSendEvening =
      link.last_evening_sent_date !== localNow.isoDate &&
      localNow.minutesOfDay >= eveningTarget &&
      localNow.minutesOfDay <= eveningTarget + 90;

    if (!shouldSendMorning && !shouldSendEvening) continue;

    // Cargar snapshot del usuario una sola vez
    const [coursesRes, delivRes, habitsRes, logsRes, remRes] = await Promise.all([
      supabase.from("courses").select("id,institution_id,name,max_grade,min_passing_grade").eq("user_id", link.user_id),
      supabase.from("deliverables").select("id,course_id,rubric_id,title,description,due_date,grade,is_completed").eq("user_id", link.user_id).order("due_date"),
      supabase.from("habits").select("id,name,target_count,unit").eq("user_id", link.user_id).order("created_at"),
      supabase.from("habit_logs").select("habit_id,current_count").eq("user_id", link.user_id).eq("log_date", localNow.isoDate),
      supabase.from("reminders").select("id,title,notes,remind_at,is_completed,sent_at").eq("user_id", link.user_id).eq("is_completed", false).order("remind_at"),
    ]);

    const logCounts = new Map<string, number>();
    for (const row of (logsRes.data ?? []) as Array<{ habit_id: string; current_count: number }>) {
      logCounts.set(row.habit_id, row.current_count ?? 0);
    }

    const courses = (coursesRes.data ?? []) as CourseRow[];
    const deliverables = (delivRes.data ?? []) as DeliverableRow[];
    const habits = (habitsRes.data ?? []) as HabitRow[];
    const reminders = (remRes.data ?? []) as ReminderRow[];

    // 2. Resumen matutino (entregables próximos/atrasados + recordatorios + hábitos)
    if (shouldSendMorning) {
      const view = buildTodayView({
        courses,
        deliverables,
        habits,
        logCounts,
        reminders,
        todayIso: localNow.isoDate,
        timeZone: tz,
        headerTitle: `☀️ <b>Buenos días — Tu plan de hoy</b>`,
        alertDays: link.deliverable_alert_days ?? [3, 1, 0],
      });
      await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
      await supabase
        .from("telegram_links")
        .update({
          last_morning_sent_date: localNow.isoDate,
          updated_at: nowUtcIso,
        })
        .eq("user_id", link.user_id);
      morningsSent++;
    }

    // 3. Recordatorio nocturno solo de hábitos pendientes
    if (shouldSendEvening) {
      const pendingHabits = habits.filter(
        (h) => (logCounts.get(h.id) ?? 0) < h.target_count,
      );
      if (pendingHabits.length > 0) {
        const view = buildHabitsView(
          pendingHabits,
          logCounts,
          "🌙 <b>Aún te faltan estos hábitos hoy</b>",
        );
        await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
        eveningsSent++;
      }
      await supabase
        .from("telegram_links")
        .update({
          last_evening_sent_date: localNow.isoDate,
          updated_at: nowUtcIso,
        })
        .eq("user_id", link.user_id);
    }
  }

  return new Response(
    JSON.stringify({
      ok: true,
      processed_users: links.length,
      reminders_sent: remindersSent,
      mornings_sent: morningsSent,
      evenings_sent: eveningsSent,
    }),
    { status: 200, headers: { "Content-Type": "application/json" } },
  );
});
