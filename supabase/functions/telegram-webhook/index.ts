import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

import { parseUserIntentWithGemini } from "../_shared/gemini.ts";
import {
  answerCallbackQuery,
  buildGradesView,
  buildHabitsView,
  buildRemindersView,
  buildTodayView,
  buildWeekView,
  CourseRow,
  DeliverableRow,
  editMessageText,
  escapeHtml,
  formatShortDateEs,
  formatTimeLocal,
  getLocalParts,
  HabitRow,
  InstitutionRow,
  localDateTimeToUtcIso,
  ReminderRow,
  RubricRow,
  sendMessage,
} from "../_shared/telegram.ts";

const BOT_TOKEN = Deno.env.get("TELEGRAM_BOT_TOKEN") ?? "";
const WEBHOOK_SECRET = Deno.env.get("TELEGRAM_WEBHOOK_SECRET") ?? "";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const GEMINI_API_KEY = Deno.env.get("GEMINI_API_KEY") ?? "";
const GEMINI_MODEL = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.5-flash-lite";

const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY);

const HELP_TEXT = [
  "🤖 <b>Study &amp; Habit Bot</b>",
  "",
  "<b>Comandos rápidos:</b>",
  "• /hoy — Entregables, recordatorios y hábitos de hoy",
  "• /habitos — Ver y sumar hábitos con botones",
  "• /semana — Próximos 7 días",
  "• /notas — Promedio y nota acumulada por curso",
  "• /recordatorios — Recordatorios pendientes",
  "• /recordar <i>YYYY-MM-DD HH:MM Título</i>",
  "• /entregable <i>Curso | Título | YYYY-MM-DD</i>",
  "• /ayuda — Ver esta guía",
  "",
  "<b>También puedes escribirme normal:</b>",
  "• <i>\"Tomé 2 vasos de agua\"</i>",
  "• <i>\"Recuérdame pagar la matrícula mañana a las 10am\"</i>",
  "• <i>\"Agregar tarea Ensayo 2 en Cálculo para el viernes\"</i>",
  "• <i>\"Crear hábito Meditar 10 minutos\"</i>",
].join("\n");

interface TelegramLinkRow {
  user_id: string;
  telegram_chat_id: number | null;
  telegram_username: string;
  link_code: string | null;
  link_code_expires_at: string | null;
  timezone: string;
  morning_time: string;
  evening_time: string;
  deliverable_alert_days: number[];
  is_enabled: boolean;
}

async function getLinkByChatId(chatId: number): Promise<TelegramLinkRow | null> {
  const { data } = await supabase
    .from("telegram_links")
    .select("*")
    .eq("telegram_chat_id", chatId)
    .maybeSingle();
  return data as TelegramLinkRow | null;
}

async function loadUserSnapshot(userId: string, todayIso: string) {
  const [instRes, coursesRes, rubricsRes, delivRes, habitsRes, logsRes, remRes] =
    await Promise.all([
      supabase.from("institutions").select("id,name,short_name,term_label").eq("user_id", userId),
      supabase.from("courses").select("id,institution_id,name,max_grade,min_passing_grade").eq("user_id", userId).order("created_at"),
      supabase.from("course_rubrics").select("id,course_id,name,weight_percent,sort_order").eq("user_id", userId),
      supabase.from("deliverables").select("id,course_id,rubric_id,title,description,due_date,grade,is_completed").eq("user_id", userId).order("due_date"),
      supabase.from("habits").select("id,name,target_count,unit").eq("user_id", userId).order("created_at"),
      supabase.from("habit_logs").select("habit_id,current_count").eq("user_id", userId).eq("log_date", todayIso),
      supabase.from("reminders").select("id,title,notes,remind_at,is_completed,sent_at").eq("user_id", userId).eq("is_completed", false).order("remind_at"),
    ]);

  const logCounts = new Map<string, number>();
  for (const row of (logsRes.data ?? []) as Array<{ habit_id: string; current_count: number }>) {
    logCounts.set(row.habit_id, row.current_count ?? 0);
  }

  return {
    institutions: (instRes.data ?? []) as InstitutionRow[],
    courses: (coursesRes.data ?? []) as CourseRow[],
    rubrics: (rubricsRes.data ?? []) as RubricRow[],
    deliverables: (delivRes.data ?? []) as DeliverableRow[],
    habits: (habitsRes.data ?? []) as HabitRow[],
    logCounts,
    reminders: (remRes.data ?? []) as ReminderRow[],
  };
}

async function upsertHabitIncrement(params: {
  userId: string;
  habit: HabitRow;
  todayIso: string;
  delta?: number;
  setCompleted?: boolean;
}): Promise<number> {
  const { userId, habit, todayIso, delta = 1, setCompleted = false } = params;
  const { data: existing } = await supabase
    .from("habit_logs")
    .select("current_count")
    .eq("user_id", userId)
    .eq("habit_id", habit.id)
    .eq("log_date", todayIso)
    .maybeSingle();

  const current = (existing as { current_count: number } | null)?.current_count ?? 0;
  const nextCount = setCompleted
    ? Math.max(current, habit.target_count)
    : Math.max(0, current + delta);

  await supabase.from("habit_logs").upsert(
    {
      user_id: userId,
      habit_id: habit.id,
      log_date: todayIso,
      current_count: nextCount,
    },
    { onConflict: "habit_id,log_date" },
  );
  return nextCount;
}

async function handleCallbackQuery(callbackQuery: Record<string, unknown>) {
  const callbackId = String(callbackQuery.id ?? "");
  const data = String(callbackQuery.data ?? "");
  const message = callbackQuery.message as Record<string, unknown> | undefined;
  const chat = message?.chat as Record<string, unknown> | undefined;
  const chatId = Number(chat?.id);
  const messageId = Number(message?.message_id);

  if (!chatId || !Number.isFinite(chatId)) {
    await answerCallbackQuery(BOT_TOKEN, callbackId);
    return;
  }

  const link = await getLinkByChatId(chatId);
  if (!link) {
    await answerCallbackQuery(BOT_TOKEN, callbackId, "Vincula tu cuenta primero.");
    return;
  }

  const tz = link.timezone || "America/Costa_Rica";
  const todayIso = getLocalParts(new Date(), tz).isoDate;
  const [entity, action, id] = data.split(":");

  if (entity === "hb" && (action === "inc" || action === "done") && id) {
    const { data: habit } = await supabase
      .from("habits")
      .select("id,name,target_count,unit")
      .eq("user_id", link.user_id)
      .eq("id", id)
      .maybeSingle();

    if (!habit) {
      await answerCallbackQuery(BOT_TOKEN, callbackId, "Hábito no encontrado.");
      return;
    }

    const next = await upsertHabitIncrement({
      userId: link.user_id,
      habit: habit as HabitRow,
      todayIso,
      delta: 1,
      setCompleted: action === "done",
    });
    const h = habit as HabitRow;
    await answerCallbackQuery(
      BOT_TOKEN,
      callbackId,
      `${h.name}: ${next}/${h.target_count} ${h.unit}`,
    );

    if (messageId) {
      const snap = await loadUserSnapshot(link.user_id, todayIso);
      const view = buildHabitsView(snap.habits, snap.logCounts);
      await editMessageText(BOT_TOKEN, chatId, messageId, view.text, view.replyMarkup);
    }
    return;
  }

  if (entity === "del" && action === "done" && id) {
    const { data: updated } = await supabase
      .from("deliverables")
      .update({ is_completed: true })
      .eq("user_id", link.user_id)
      .eq("id", id)
      .select("title")
      .maybeSingle();

    await answerCallbackQuery(
      BOT_TOKEN,
      callbackId,
      updated ? `Completado: ${(updated as { title: string }).title}` : "Listo",
    );

    if (messageId) {
      const snap = await loadUserSnapshot(link.user_id, todayIso);
      const view = buildTodayView({
        ...snap,
        todayIso,
        timeZone: tz,
        alertDays: link.deliverable_alert_days,
      });
      await editMessageText(BOT_TOKEN, chatId, messageId, view.text, view.replyMarkup);
    }
    return;
  }

  if (entity === "rem" && action === "done" && id) {
    await supabase
      .from("reminders")
      .update({ is_completed: true })
      .eq("user_id", link.user_id)
      .eq("id", id);

    await answerCallbackQuery(BOT_TOKEN, callbackId, "Recordatorio completado ✅");

    if (messageId) {
      const snap = await loadUserSnapshot(link.user_id, todayIso);
      const view = buildRemindersView(snap.reminders, tz);
      await editMessageText(BOT_TOKEN, chatId, messageId, view.text, view.replyMarkup);
    }
    return;
  }

  await answerCallbackQuery(BOT_TOKEN, callbackId);
}

async function handleLinkCommand(
  chatId: number,
  username: string,
  rawCode: string,
) {
  const code = rawCode.trim().toUpperCase();
  if (!code) {
    await sendMessage(
      BOT_TOKEN,
      chatId,
      "Abre <b>Study &amp; Habit</b> → toca la campana <b>Telegram y recordatorios</b> → genera tu código y envíame:\n<code>/vincular ABC123</code>",
    );
    return;
  }

  const { data: row } = await supabase
    .from("telegram_links")
    .select("*")
    .eq("link_code", code)
    .maybeSingle();

  if (!row) {
    await sendMessage(
      BOT_TOKEN,
      chatId,
      "❌ Código inválido. Genera un código nuevo desde la app.",
    );
    return;
  }

  const expiresAt = row.link_code_expires_at
    ? new Date(row.link_code_expires_at as string).getTime()
    : 0;
  if (expiresAt < Date.now()) {
    await sendMessage(
      BOT_TOKEN,
      chatId,
      "⏰ Ese código expiró. Genera uno nuevo en la app.",
    );
    return;
  }

  // Limpiar si este chat estaba vinculado a otro usuario previamente
  await supabase
    .from("telegram_links")
    .update({ telegram_chat_id: null })
    .eq("telegram_chat_id", chatId)
    .neq("user_id", row.user_id);

  const { error } = await supabase
    .from("telegram_links")
    .update({
      telegram_chat_id: chatId,
      telegram_username: username,
      link_code: null,
      link_code_expires_at: null,
      is_enabled: true,
      updated_at: new Date().toISOString(),
    })
    .eq("user_id", row.user_id);

  if (error) {
    await sendMessage(BOT_TOKEN, chatId, "❌ No se pudo vincular la cuenta. Intenta de nuevo.");
    return;
  }

  await sendMessage(
    BOT_TOKEN,
    chatId,
    `✅ <b>¡Cuenta vinculada correctamente!</b>\n\nYa puedes recibir recordatorios automáticos y enviarme tus hábitos o tareas.\n\n${HELP_TEXT}`,
  );
}

function tryQuickHabitShortcut(
  text: string,
  habits: HabitRow[],
): { habit: HabitRow; delta: number } | null {
  const match = /^\+\s*(\d+)\s+(.+)$/.exec(text.trim());
  if (!match) return null;
  const delta = Number(match[1]);
  const query = match[2].trim().toLowerCase();
  if (!Number.isFinite(delta) || delta <= 0 || !query) return null;

  const found = habits.find((h) => h.name.toLowerCase().includes(query));
  if (!found) return null;
  return { habit: found, delta };
}

async function handleTextMessage(message: Record<string, unknown>) {
  const chat = message.chat as Record<string, unknown> | undefined;
  const from = message.from as Record<string, unknown> | undefined;
  const chatId = Number(chat?.id);
  const username = String(from?.username ?? "");
  const text = String(message.text ?? "").trim();

  if (!chatId || !Number.isFinite(chatId) || !text) return;

  // Comandos públicos antes de vincular
  if (text === "/start" || text.startsWith("/start ")) {
    const startArg = text.split(/\s+/)[1] ?? "";
    if (startArg) {
      await handleLinkCommand(chatId, username, startArg);
      return;
    }
    const existing = await getLinkByChatId(chatId);
    if (existing) {
      await sendMessage(BOT_TOKEN, chatId, `👋 ¡Hola de nuevo!\n\n${HELP_TEXT}`);
    } else {
      await sendMessage(
        BOT_TOKEN,
        chatId,
        "👋 ¡Bienvenido a <b>Study &amp; Habit Bot</b>!\n\nPara vincular tu cuenta:\n1. Abre la app <b>Study &amp; Habit</b>.\n2. Toca el ícono de campana (<b>Telegram y recordatorios</b>).\n3. Pulsa <b>Generar código</b> y envíame aquí:\n<code>/vincular TU_CODIGO</code>",
      );
    }
    return;
  }

  if (text.startsWith("/vincular")) {
    const code = text.replace(/^\/vincular(@\w+)?\s*/, "");
    await handleLinkCommand(chatId, username, code);
    return;
  }

  const link = await getLinkByChatId(chatId);
  if (!link) {
    await sendMessage(
      BOT_TOKEN,
      chatId,
      "Primero vincula tu cuenta con <code>/vincular TU_CODIGO</code> (genera el código dentro de la app).",
    );
    return;
  }

  const tz = link.timezone || "America/Costa_Rica";
  const localNow = getLocalParts(new Date(), tz);
  const snap = await loadUserSnapshot(link.user_id, localNow.isoDate);

  const cmd = text.split(/\s+/)[0].split("@")[0].toLowerCase();

  if (cmd === "/ayuda" || cmd === "/help") {
    await sendMessage(BOT_TOKEN, chatId, HELP_TEXT);
    return;
  }
  if (cmd === "/hoy") {
    const view = buildTodayView({
      ...snap,
      todayIso: localNow.isoDate,
      timeZone: tz,
      alertDays: link.deliverable_alert_days,
    });
    await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
    return;
  }
  if (cmd === "/habitos") {
    const view = buildHabitsView(snap.habits, snap.logCounts);
    await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
    return;
  }
  if (cmd === "/semana") {
    const view = buildWeekView({
      courses: snap.courses,
      deliverables: snap.deliverables,
      reminders: snap.reminders,
      todayIso: localNow.isoDate,
      timeZone: tz,
    });
    await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
    return;
  }
  if (cmd === "/notas") {
    const msg = buildGradesView(
      snap.institutions,
      snap.courses,
      snap.rubrics,
      snap.deliverables,
    );
    await sendMessage(BOT_TOKEN, chatId, msg);
    return;
  }
  if (cmd === "/recordatorios") {
    const view = buildRemindersView(snap.reminders, tz);
    await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
    return;
  }
  if (cmd === "/recordar") {
    const args = text.replace(/^\/recordar(@\w+)?\s*/, "");
    const m = /^(\d{4}-\d{2}-\d{2})\s+(\d{1,2}:\d{2})\s+(.+)$/.exec(args);
    if (!m) {
      await sendMessage(
        BOT_TOKEN,
        chatId,
        "Formato: <code>/recordar 2026-12-28 17:00 Pagar matrícula</code>\nO escríbemelo en lenguaje natural.",
      );
      return;
    }
    const hhmm = m[2].padStart(5, "0");
    const utcIso = localDateTimeToUtcIso(`${m[1]}T${hhmm}`, tz);
    const title = m[3].trim();
    const { data: created } = await supabase
      .from("reminders")
      .insert({ user_id: link.user_id, title, remind_at: utcIso })
      .select()
      .single();
    await sendMessage(
      BOT_TOKEN,
      chatId,
      `⏰ <b>Recordatorio guardado</b>\n• ${escapeHtml(title)}\n• 🕒 ${formatTimeLocal(utcIso, tz)}`,
      created
        ? {
          inline_keyboard: [
            [{ text: "✅ Marcar hecho", callback_data: `rem:done:${created.id}` }],
          ],
        }
        : undefined,
    );
    return;
  }
  if (cmd === "/entregable") {
    const raw = text.replace(/^\/entregable(@\w+)?\s*/, "");
    const parts = raw.split("|").map((s) => s.trim());
    if (parts.length < 3 || !/^\d{4}-\d{2}-\d{2}$/.test(parts[2])) {
      await sendMessage(
        BOT_TOKEN,
        chatId,
        "Formato: <code>/entregable Curso | Título | YYYY-MM-DD</code>",
      );
      return;
    }
    const [courseQuery, title, dueDate] = parts;
    const course = snap.courses.find((c) =>
      c.name.toLowerCase().includes(courseQuery.toLowerCase())
    );
    if (!course) {
      await sendMessage(
        BOT_TOKEN,
        chatId,
        `No encontré el curso "<b>${escapeHtml(courseQuery)}</b>". Crea el curso en la app primero.`,
      );
      return;
    }
    const { data: created } = await supabase
      .from("deliverables")
      .insert({
        user_id: link.user_id,
        course_id: course.id,
        title,
        due_date: dueDate,
        is_completed: false,
      })
      .select()
      .single();
    await sendMessage(
      BOT_TOKEN,
      chatId,
      `📚 <b>Entregable agregado</b>\n• ${escapeHtml(title)}\n• Curso: ${escapeHtml(course.name)}\n• Fecha: ${formatShortDateEs(dueDate)}`,
      created
        ? {
          inline_keyboard: [
            [{ text: "✅ Completar", callback_data: `del:done:${created.id}` }],
          ],
        }
        : undefined,
    );
    return;
  }

  // Atajo sin IA: "+1 agua"
  const quick = tryQuickHabitShortcut(text, snap.habits);
  if (quick) {
    const next = await upsertHabitIncrement({
      userId: link.user_id,
      habit: quick.habit,
      todayIso: localNow.isoDate,
      delta: quick.delta,
    });
    const done = next >= quick.habit.target_count ? " 🎉 ¡Meta cumplida!" : "";
    await sendMessage(
      BOT_TOKEN,
      chatId,
      `✅ <b>${escapeHtml(quick.habit.name)}</b>: ${next}/${quick.habit.target_count} ${escapeHtml(quick.habit.unit)}${done}`,
    );
    return;
  }

  // Lenguaje natural con Gemini API (si GEMINI_API_KEY está configurada)
  const intent = await parseUserIntentWithGemini({
    text,
    apiKey: GEMINI_API_KEY,
    model: GEMINI_MODEL,
    todayIso: localNow.isoDate,
    hhmm: localNow.hhmm,
    weekdayEs: localNow.weekdayEs,
    timeZone: tz,
    courses: snap.courses,
    habits: snap.habits,
  });

  if (!intent) {
    await sendMessage(
      BOT_TOKEN,
      chatId,
      GEMINI_API_KEY
        ? "No pude entender ese mensaje. Prueba con /ayuda para ver los comandos."
        : "El modo de lenguaje natural (Gemini) no está activado aún.\n\nUsa comandos como /hoy, /habitos, /semana, /recordar o atajos como <code>+1 agua</code>.",
    );
    return;
  }

  switch (intent.action) {
    case "show_today": {
      const view = buildTodayView({
        ...snap,
        todayIso: localNow.isoDate,
        timeZone: tz,
        alertDays: link.deliverable_alert_days,
      });
      await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
      return;
    }
    case "show_week": {
      const view = buildWeekView({
        courses: snap.courses,
        deliverables: snap.deliverables,
        reminders: snap.reminders,
        todayIso: localNow.isoDate,
        timeZone: tz,
      });
      await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
      return;
    }
    case "show_habits": {
      const view = buildHabitsView(snap.habits, snap.logCounts);
      await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
      return;
    }
    case "show_grades": {
      await sendMessage(
        BOT_TOKEN,
        chatId,
        buildGradesView(
          snap.institutions,
          snap.courses,
          snap.rubrics,
          snap.deliverables,
        ),
      );
      return;
    }
    case "show_reminders": {
      const view = buildRemindersView(snap.reminders, tz);
      await sendMessage(BOT_TOKEN, chatId, view.text, view.replyMarkup);
      return;
    }
    case "log_habit": {
      const habit = snap.habits.find((h) => h.id === intent.habit_id);
      if (!habit) {
        await sendMessage(
          BOT_TOKEN,
          chatId,
          "No encontré ese hábito en tu cuenta. Usa /habitos para ver la lista.",
        );
        return;
      }
      const next = await upsertHabitIncrement({
        userId: link.user_id,
        habit,
        todayIso: localNow.isoDate,
        delta: intent.delta ?? 1,
        setCompleted: Boolean(intent.set_completed),
      });
      const badge = next >= habit.target_count ? " 🎉 ¡Meta cumplida!" : "";
      await sendMessage(
        BOT_TOKEN,
        chatId,
        `🎯 <b>${escapeHtml(habit.name)}</b> actualizado: <b>${next}/${habit.target_count} ${escapeHtml(habit.unit)}</b>${badge}`,
        next < habit.target_count
          ? {
            inline_keyboard: [
              [{ text: `+1 ${habit.name}`, callback_data: `hb:inc:${habit.id}` }],
            ],
          }
          : undefined,
      );
      return;
    }
    case "create_habit": {
      const name = (intent.habit_name ?? intent.title ?? "").trim();
      if (!name) {
        await sendMessage(BOT_TOKEN, chatId, "¿Cómo se llama el hábito que quieres crear?");
        return;
      }
      const target = Math.max(1, Number(intent.target_count ?? 1));
      const unit = (intent.unit ?? "veces").trim() || "veces";
      const { data: created } = await supabase
        .from("habits")
        .insert({
          user_id: link.user_id,
          name,
          color_hex: "#10B981",
          target_count: target,
          unit,
        })
        .select()
        .single();
      await sendMessage(
        BOT_TOKEN,
        chatId,
        `✨ <b>Hábito creado</b>\n• ${escapeHtml(name)} (${target} ${escapeHtml(unit)}/día)`,
        created
          ? {
            inline_keyboard: [
              [{ text: `+1 ${name}`, callback_data: `hb:inc:${created.id}` }],
            ],
          }
          : undefined,
      );
      return;
    }
    case "create_deliverable": {
      const title = (intent.title ?? "").trim();
      const dueDate = (intent.due_date ?? localNow.isoDate).trim();
      const course =
        snap.courses.find((c) => c.id === intent.course_id) ?? snap.courses[0];
      if (!title || !course || !/^\d{4}-\d{2}-\d{2}$/.test(dueDate)) {
        await sendMessage(
          BOT_TOKEN,
          chatId,
          "Para crear un entregable dime el curso, título y fecha (o usa <code>/entregable Curso | Título | YYYY-MM-DD</code>).",
        );
        return;
      }
      const { data: created } = await supabase
        .from("deliverables")
        .insert({
          user_id: link.user_id,
          course_id: course.id,
          title,
          description: (intent.description ?? "").trim(),
          due_date: dueDate,
          is_completed: false,
        })
        .select()
        .single();
      await sendMessage(
        BOT_TOKEN,
        chatId,
        `📚 <b>Entregable agregado</b>\n• ${escapeHtml(title)}\n• Curso: ${escapeHtml(course.name)}\n• Fecha: ${formatShortDateEs(dueDate)}`,
        created
          ? {
            inline_keyboard: [
              [{ text: "✅ Completar", callback_data: `del:done:${created.id}` }],
            ],
          }
          : undefined,
      );
      return;
    }
    case "create_reminder": {
      const title = (intent.title ?? "").trim();
      const localDt = (intent.remind_at_local ?? "").trim();
      if (!title || !localDt) {
        await sendMessage(
          BOT_TOKEN,
          chatId,
          "¿Qué te recuerdo y para qué día/hora? Ej: <i>\"Recuérdame entregar el ensayo mañana a las 5pm\"</i>",
        );
        return;
      }
      let utcIso: string;
      try {
        utcIso = localDateTimeToUtcIso(localDt, tz);
      } catch {
        await sendMessage(BOT_TOKEN, chatId, "No pude interpretar la fecha/hora del recordatorio.");
        return;
      }
      const { data: created } = await supabase
        .from("reminders")
        .insert({
          user_id: link.user_id,
          title,
          notes: (intent.description ?? "").trim(),
          remind_at: utcIso,
        })
        .select()
        .single();
      await sendMessage(
        BOT_TOKEN,
        chatId,
        `⏰ <b>Recordatorio programado</b>\n• ${escapeHtml(title)}\n• 🕒 ${formatTimeLocal(utcIso, tz)}`,
        created
          ? {
            inline_keyboard: [
              [{ text: "✅ Marcar hecho", callback_data: `rem:done:${created.id}` }],
            ],
          }
          : undefined,
      );
      return;
    }
    case "complete_deliverable": {
      const query = (intent.deliverable_query ?? intent.title ?? "").toLowerCase().trim();
      const match = snap.deliverables.find(
        (d) => !d.is_completed && d.title.toLowerCase().includes(query),
      );
      if (!match) {
        await sendMessage(
          BOT_TOKEN,
          chatId,
          "No encontré ese entregable pendiente. Usa /semana o /hoy para verlo con botones.",
        );
        return;
      }
      await supabase
        .from("deliverables")
        .update({ is_completed: true })
        .eq("user_id", link.user_id)
        .eq("id", match.id);
      await sendMessage(
        BOT_TOKEN,
        chatId,
        `✅ <b>Entregable completado:</b> ${escapeHtml(match.title)}`,
      );
      return;
    }
    default: {
      await sendMessage(
        BOT_TOKEN,
        chatId,
        intent.reply_hint
          ? escapeHtml(intent.reply_hint)
          : "No entendí bien. Usa /ayuda para ver lo que puedo hacer.",
      );
    }
  }
}

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") {
    return new Response("Method Not Allowed", { status: 405 });
  }

  // Validar secreto del webhook configurado con Telegram
  if (WEBHOOK_SECRET) {
    const provided = req.headers.get("x-telegram-bot-api-secret-token") ?? "";
    if (provided !== WEBHOOK_SECRET) {
      return new Response("Unauthorized", { status: 401 });
    }
  }

  try {
    const update = await req.json() as Record<string, unknown>;
    if (update.callback_query) {
      await handleCallbackQuery(update.callback_query as Record<string, unknown>);
    } else if (update.message) {
      await handleTextMessage(update.message as Record<string, unknown>);
    }
  } catch (err) {
    console.error("Webhook error:", err);
  }

  return new Response(JSON.stringify({ ok: true }), {
    status: 200,
    headers: { "Content-Type": "application/json" },
  });
});
