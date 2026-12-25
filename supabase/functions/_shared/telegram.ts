export interface InlineKeyboardButton {
  text: string;
  callback_data: string;
}

export interface InlineKeyboardMarkup {
  inline_keyboard: InlineKeyboardButton[][];
}

export interface InstitutionRow {
  id: string;
  name: string;
  short_name: string;
  term_label: string;
}

export interface CourseRow {
  id: string;
  institution_id: string | null;
  name: string;
  max_grade: number;
  min_passing_grade: number;
}

export interface RubricRow {
  id: string;
  course_id: string;
  name: string;
  weight_percent: number;
  sort_order: number;
}

export interface DeliverableRow {
  id: string;
  course_id: string;
  rubric_id: string | null;
  title: string;
  description: string;
  due_date: string; // YYYY-MM-DD
  grade: number | null;
  is_completed: boolean;
}

export interface HabitRow {
  id: string;
  name: string;
  target_count: number;
  unit: string;
}

export interface ReminderRow {
  id: string;
  title: string;
  notes: string;
  remind_at: string; // ISO UTC
  is_completed: boolean;
  sent_at: string | null;
}

export function escapeHtml(raw: string): string {
  return raw
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;");
}

function formatScore(value: number): string {
  const rounded = Math.round(value * 10) / 10;
  return Number.isInteger(rounded) ? `${rounded}` : rounded.toFixed(1);
}

function truncateLabel(text: string, maxLen = 20): string {
  const clean = text.trim();
  if (clean.length <= maxLen) return clean;
  return `${clean.slice(0, maxLen - 1)}…`;
}

// -----------------------------------------------------------------------------
// Telegram Bot API helpers
// -----------------------------------------------------------------------------

async function callTelegram(
  token: string,
  method: string,
  body: Record<string, unknown>,
): Promise<Response> {
  return await fetch(`https://api.telegram.org/bot${token}/${method}`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify(body),
  });
}

export async function sendMessage(
  token: string,
  chatId: number,
  text: string,
  replyMarkup?: InlineKeyboardMarkup,
): Promise<void> {
  const payload: Record<string, unknown> = {
    chat_id: chatId,
    text,
    parse_mode: "HTML",
    disable_web_page_preview: true,
  };
  if (replyMarkup && replyMarkup.inline_keyboard.length > 0) {
    payload.reply_markup = replyMarkup;
  }
  const res = await callTelegram(token, "sendMessage", payload);
  if (!res.ok) {
    const errText = await res.text();
    console.error("Telegram sendMessage failed:", res.status, errText);
  }
}

export async function editMessageText(
  token: string,
  chatId: number,
  messageId: number,
  text: string,
  replyMarkup?: InlineKeyboardMarkup,
): Promise<void> {
  const payload: Record<string, unknown> = {
    chat_id: chatId,
    message_id: messageId,
    text,
    parse_mode: "HTML",
    disable_web_page_preview: true,
  };
  if (replyMarkup) {
    payload.reply_markup = replyMarkup;
  }
  const res = await callTelegram(token, "editMessageText", payload);
  if (!res.ok) {
    const errText = await res.text();
    if (!errText.includes("message is not modified")) {
      console.error("Telegram editMessageText failed:", res.status, errText);
    }
  }
}

export async function answerCallbackQuery(
  token: string,
  callbackQueryId: string,
  text?: string,
): Promise<void> {
  const payload: Record<string, unknown> = {
    callback_query_id: callbackQueryId,
  };
  if (text) payload.text = text;
  await callTelegram(token, "answerCallbackQuery", payload);
}

// -----------------------------------------------------------------------------
// Timezone helpers (sin dependencias externas)
// -----------------------------------------------------------------------------

export interface LocalParts {
  isoDate: string; // YYYY-MM-DD
  hhmm: string; // HH:MM
  minutesOfDay: number;
  weekdayEs: string;
}

export function getLocalParts(date: Date, timeZone: string): LocalParts {
  const tz = timeZone || "America/Costa_Rica";
  const fmt = new Intl.DateTimeFormat("en-CA", {
    timeZone: tz,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    hour12: false,
  });
  const parts = fmt.formatToParts(date);
  const get = (type: string) =>
    parts.find((p) => p.type === type)?.value ?? "00";
  const year = get("year");
  const month = get("month");
  const day = get("day");
  let hour = Number(get("hour"));
  if (hour === 24) hour = 0;
  const minute = Number(get("minute"));
  const hh = String(hour).padStart(2, "0");
  const mm = String(minute).padStart(2, "0");

  const weekdayEs = new Intl.DateTimeFormat("es-CR", {
    timeZone: tz,
    weekday: "long",
  }).format(date);

  return {
    isoDate: `${year}-${month}-${day}`,
    hhmm: `${hh}:${mm}`,
    minutesOfDay: hour * 60 + minute,
    weekdayEs,
  };
}

export function addDaysIso(isoDate: string, days: number): string {
  const [y, m, d] = isoDate.split("-").map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d + days));
  return dt.toISOString().slice(0, 10);
}

export function diffDaysIso(fromIso: string, toIso: string): number {
  const [y1, m1, d1] = fromIso.split("-").map(Number);
  const [y2, m2, d2] = toIso.split("-").map(Number);
  const ms1 = Date.UTC(y1, m1 - 1, d1);
  const ms2 = Date.UTC(y2, m2 - 1, d2);
  return Math.round((ms2 - ms1) / 86_400_000);
}

export function parseTimeToMinutes(hhmm: string): number {
  const match = /^(\d{1,2}):(\d{2})$/.exec((hhmm || "").trim());
  if (!match) return 8 * 60;
  const h = Math.min(23, Math.max(0, Number(match[1])));
  const m = Math.min(59, Math.max(0, Number(match[2])));
  return h * 60 + m;
}

/**
 * Convierte una fecha/hora local "YYYY-MM-DDTHH:MM" en zona IANA `timeZone`
 * a un string ISO en UTC sin depender de librerías externas.
 */
export function localDateTimeToUtcIso(
  localIsoDateTime: string,
  timeZone: string,
): string {
  const tz = timeZone || "America/Costa_Rica";
  const match = /^(\d{4})-(\d{2})-(\d{2})[T ](\d{2}):(\d{2})/.exec(
    localIsoDateTime.trim(),
  );
  if (!match) {
    throw new Error(`Fecha/hora local inválida: ${localIsoDateTime}`);
  }
  const [, yStr, mStr, dStr, hStr, minStr] = match;
  const targetUtcMs = Date.UTC(
    Number(yStr),
    Number(mStr) - 1,
    Number(dStr),
    Number(hStr),
    Number(minStr),
    0,
  );

  // Obtener el offset actual de la zona horaria respecto a UTC en esa fecha aproximada
  const probe = new Date(targetUtcMs);
  const parts = new Intl.DateTimeFormat("en-CA", {
    timeZone: tz,
    year: "numeric",
    month: "2-digit",
    day: "2-digit",
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit",
    hour12: false,
  }).formatToParts(probe);
  const get = (type: string) =>
    Number(parts.find((p) => p.type === type)?.value ?? 0);
  let pHour = get("hour");
  if (pHour === 24) pHour = 0;
  const asIfUtcMs = Date.UTC(
    get("year"),
    get("month") - 1,
    get("day"),
    pHour,
    get("minute"),
    get("second"),
  );
  const offsetMs = asIfUtcMs - targetUtcMs;
  return new Date(targetUtcMs - offsetMs).toISOString();
}

export function formatTimeLocal(utcIso: string, timeZone: string): string {
  const dt = new Date(utcIso);
  const parts = getLocalParts(dt, timeZone);
  return `${formatShortDateEs(parts.isoDate)} ${parts.hhmm}`;
}

export function formatShortDateEs(isoDate: string): string {
  const [y, m, d] = isoDate.split("-").map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d, 12, 0, 0));
  return new Intl.DateTimeFormat("es-CR", {
    timeZone: "UTC",
    weekday: "short",
    day: "numeric",
    month: "short",
  }).format(dt);
}

// -----------------------------------------------------------------------------
// Message & Inline Keyboard Builders
// -----------------------------------------------------------------------------

export function buildHabitsView(
  habits: HabitRow[],
  logCounts: Map<string, number>,
  title = "🎯 <b>Tus hábitos de hoy</b>",
): { text: string; replyMarkup?: InlineKeyboardMarkup } {
  if (habits.length === 0) {
    return {
      text: `${title}\n\nTodavía no tienes hábitos creados. Escríbeme algo como:\n<i>"Crear hábito Leer 20 páginas al día"</i>`,
    };
  }

  let completed = 0;
  const lines: string[] = [];
  const keyboard: InlineKeyboardButton[][] = [];

  for (const h of habits) {
    const count = logCounts.get(h.id) ?? 0;
    const isDone = count >= h.target_count;
    if (isDone) completed++;
    const icon = isDone ? "✅" : "▫️";
    lines.push(
      `${icon} <b>${escapeHtml(h.name)}</b>: ${count}/${h.target_count} ${escapeHtml(h.unit)}`,
    );

    if (!isDone) {
      const short = truncateLabel(h.name, 16);
      const row: InlineKeyboardButton[] = [
        { text: `+1 ${short}`, callback_data: `hb:inc:${h.id}` },
      ];
      if (h.target_count > 1) {
        row.push({ text: `✅ Completar`, callback_data: `hb:done:${h.id}` });
      }
      keyboard.push(row);
    }
  }

  const pct = Math.round((completed / habits.length) * 100);
  const text = `${title} (${completed}/${habits.length} • ${pct}%)\n\n${lines.join("\n")}`;
  return {
    text,
    replyMarkup: keyboard.length > 0 ? { inline_keyboard: keyboard } : undefined,
  };
}

export function buildTodayView(params: {
  courses: CourseRow[];
  deliverables: DeliverableRow[];
  habits: HabitRow[];
  logCounts: Map<string, number>;
  reminders: ReminderRow[];
  todayIso: string;
  timeZone: string;
  headerTitle?: string;
  alertDays?: number[];
}): { text: string; replyMarkup?: InlineKeyboardMarkup } {
  const {
    courses,
    deliverables,
    habits,
    logCounts,
    reminders,
    todayIso,
    timeZone,
    headerTitle = `📅 <b>Resumen de hoy (${formatShortDateEs(todayIso)})</b>`,
    alertDays = [3, 1, 0],
  } = params;

  const courseMap = new Map(courses.map((c) => [c.id, c]));
  const sections: string[] = [headerTitle];
  const keyboard: InlineKeyboardButton[][] = [];

  // 1. Entregables atrasados, de hoy o en días de alerta
  const pending = deliverables.filter((d) => !d.is_completed);
  const overdue = pending.filter((d) => d.due_date < todayIso);
  const alertSet = new Set(alertDays);
  const upcomingAlerts = pending
    .filter((d) => {
      const diff = diffDaysIso(todayIso, d.due_date);
      return diff >= 0 && (diff === 0 || alertSet.has(diff));
    })
    .sort((a, b) => a.due_date.localeCompare(b.due_date));

  if (overdue.length > 0) {
    sections.push(
      "\n🔴 <b>Atrasados</b>\n" +
        overdue
          .slice(0, 5)
          .map((d) => {
            const cName = courseMap.get(d.course_id)?.name ?? "Curso";
            return `• <b>${escapeHtml(d.title)}</b> (${escapeHtml(cName)} • ${formatShortDateEs(d.due_date)})`;
          })
          .join("\n"),
    );
    for (const d of overdue.slice(0, 2)) {
      keyboard.push([
        {
          text: `✅ ${truncateLabel(d.title, 22)}`,
          callback_data: `del:done:${d.id}`,
        },
      ]);
    }
  }

  if (upcomingAlerts.length > 0) {
    sections.push(
      "\n📚 <b>Entregables próximos</b>\n" +
        upcomingAlerts
          .slice(0, 8)
          .map((d) => {
            const diff = diffDaysIso(todayIso, d.due_date);
            const when =
              diff === 0 ? "Hoy" : diff === 1 ? "Mañana" : `En ${diff} días`;
            const cName = courseMap.get(d.course_id)?.name ?? "Curso";
            return `• <b>${escapeHtml(d.title)}</b> — ${escapeHtml(cName)} (<i>${when}</i>)`;
          })
          .join("\n"),
    );
    for (const d of upcomingAlerts.slice(0, 2)) {
      if (diffDaysIso(todayIso, d.due_date) === 0) {
        keyboard.push([
          {
            text: `✅ ${truncateLabel(d.title, 22)}`,
            callback_data: `del:done:${d.id}`,
          },
        ]);
      }
    }
  } else if (overdue.length === 0) {
    sections.push("\n📚 <b>Entregables:</b> ¡Sin pendientes urgentes!");
  }

  // 2. Recordatorios de hoy
  const todayReminders = reminders.filter((r) => {
    if (r.is_completed) return false;
    return getLocalParts(new Date(r.remind_at), timeZone).isoDate <= todayIso;
  });
  if (todayReminders.length > 0) {
    sections.push(
      "\n⏰ <b>Recordatorios</b>\n" +
        todayReminders
          .slice(0, 6)
          .map(
            (r) =>
              `• ${escapeHtml(r.title)} (<i>${formatTimeLocal(r.remind_at, timeZone)}</i>)`,
          )
          .join("\n"),
    );
  }

  // 3. Hábitos del día
  if (habits.length > 0) {
    let completed = 0;
    const hLines = habits.map((h) => {
      const cnt = logCounts.get(h.id) ?? 0;
      const done = cnt >= h.target_count;
      if (done) completed++;
      return `${done ? "✅" : "▫️"} ${escapeHtml(h.name)}: ${cnt}/${h.target_count} ${escapeHtml(h.unit)}`;
    });
    const pct = Math.round((completed / habits.length) * 100);
    sections.push(
      `\n🎯 <b>Hábitos (${completed}/${habits.length} • ${pct}%)</b>\n${hLines.join("\n")}`,
    );
    // Agregar hasta 3 botones rápidos para hábitos pendientes
    const pendingHabits = habits.filter(
      (h) => (logCounts.get(h.id) ?? 0) < h.target_count,
    );
    for (const h of pendingHabits.slice(0, 3)) {
      keyboard.push([
        {
          text: `+1 ${truncateLabel(h.name, 18)}`,
          callback_data: `hb:inc:${h.id}`,
        },
      ]);
    }
  }

  return {
    text: sections.join("\n"),
    replyMarkup: keyboard.length > 0 ? { inline_keyboard: keyboard } : undefined,
  };
}

export function buildWeekView(params: {
  courses: CourseRow[];
  deliverables: DeliverableRow[];
  reminders: ReminderRow[];
  todayIso: string;
  timeZone: string;
}): { text: string; replyMarkup?: InlineKeyboardMarkup } {
  const { courses, deliverables, reminders, todayIso, timeZone } = params;
  const courseMap = new Map(courses.map((c) => [c.id, c]));
  const endIso = addDaysIso(todayIso, 7);

  const pendingDeliverables = deliverables
    .filter((d) => !d.is_completed && d.due_date <= endIso)
    .sort((a, b) => a.due_date.localeCompare(b.due_date));

  const pendingReminders = reminders
    .filter((r) => {
      if (r.is_completed) return false;
      const rDate = getLocalParts(new Date(r.remind_at), timeZone).isoDate;
      return rDate <= endIso;
    })
    .sort((a, b) => a.remind_at.localeCompare(b.remind_at));

  const lines: string[] = ["🗓️ <b>Próximos 7 días</b>"];
  const keyboard: InlineKeyboardButton[][] = [];

  if (pendingDeliverables.length === 0 && pendingReminders.length === 0) {
    lines.push("\n¡Semana despejada! No hay entregables ni recordatorios pendientes.");
    return { text: lines.join("\n") };
  }

  if (pendingDeliverables.length > 0) {
    lines.push("\n📚 <b>Entregables</b>");
    for (const d of pendingDeliverables.slice(0, 12)) {
      const cName = courseMap.get(d.course_id)?.name ?? "Curso";
      const overdueTag = d.due_date < todayIso ? " 🔴" : "";
      lines.push(
        `• <b>${formatShortDateEs(d.due_date)}</b>: ${escapeHtml(d.title)} (${escapeHtml(cName)})${overdueTag}`,
      );
    }
    for (const d of pendingDeliverables.slice(0, 3)) {
      keyboard.push([
        {
          text: `✅ ${truncateLabel(d.title, 22)}`,
          callback_data: `del:done:${d.id}`,
        },
      ]);
    }
  }

  if (pendingReminders.length > 0) {
    lines.push("\n⏰ <b>Recordatorios</b>");
    for (const r of pendingReminders.slice(0, 8)) {
      lines.push(
        `• <b>${formatTimeLocal(r.remind_at, timeZone)}</b>: ${escapeHtml(r.title)}`,
      );
    }
  }

  return {
    text: lines.join("\n"),
    replyMarkup: keyboard.length > 0 ? { inline_keyboard: keyboard } : undefined,
  };
}

export function buildRemindersView(
  reminders: ReminderRow[],
  timeZone: string,
): { text: string; replyMarkup?: InlineKeyboardMarkup } {
  const pending = reminders
    .filter((r) => !r.is_completed)
    .sort((a, b) => a.remind_at.localeCompare(b.remind_at));

  if (pending.length === 0) {
    return {
      text:
        "⏰ <b>Recordatorios pendientes</b>\n\nNo tienes recordatorios activos.\n" +
        'Escríbeme algo como: <i>"Recuérdame pagar la matrícula el viernes a las 5pm"</i>',
    };
  }

  const lines = pending.slice(0, 10).map((r) => {
    const sent = r.sent_at ? " (enviado)" : "";
    return `• <b>${escapeHtml(r.title)}</b>\n   🕒 ${formatTimeLocal(r.remind_at, timeZone)}${sent}`;
  });
  const keyboard: InlineKeyboardButton[][] = pending.slice(0, 5).map((r) => [
    {
      text: `✅ ${truncateLabel(r.title, 22)}`,
      callback_data: `rem:done:${r.id}`,
    },
  ]);

  return {
    text: `⏰ <b>Recordatorios pendientes (${pending.length})</b>\n\n${lines.join("\n")}`,
    replyMarkup: { inline_keyboard: keyboard },
  };
}

export function buildGradesView(
  institutions: InstitutionRow[],
  courses: CourseRow[],
  rubrics: RubricRow[],
  deliverables: DeliverableRow[],
): string {
  if (courses.length === 0) {
    return "📊 <b>Tus notas</b>\n\nAún no tienes cursos registrados en la app.";
  }
  const instMap = new Map(institutions.map((i) => [i.id, i]));
  const lines: string[] = ["📊 <b>Resumen de notas</b>\n"];

  for (const c of courses) {
    const cRubrics = rubrics.filter((r) => r.course_id === c.id);
    const cDeliv = deliverables.filter((d) => d.course_id === c.id);
    let earned = 0;
    let evaluatedPct = 0;

    if (cRubrics.length > 0) {
      for (const r of cRubrics) {
        const items = cDeliv.filter((d) => d.rubric_id === r.id);
        if (items.length === 0) continue;
        const share = r.weight_percent / items.length;
        for (const d of items) {
          if (d.grade != null) {
            earned += Number(d.grade) * (share / 100);
            evaluatedPct += share;
          }
        }
      }
    } else if (cDeliv.length > 0) {
      const share = 100 / cDeliv.length;
      for (const d of cDeliv) {
        if (d.grade != null) {
          earned += Number(d.grade) * (share / 100);
          evaluatedPct += share;
        }
      }
    }

    const inst = c.institution_id ? instMap.get(c.institution_id) : undefined;
    const tag = inst
      ? ` (${escapeHtml(inst.short_name || inst.name)})`
      : "";
    const avg =
      evaluatedPct > 0 ? earned / (evaluatedPct / 100) : null;
    const status =
      earned + 1e-6 >= c.min_passing_grade
        ? "✅"
        : evaluatedPct === 0
          ? "▫️"
          : "📈";

    lines.push(
      `${status} <b>${escapeHtml(c.name)}</b>${tag}\n` +
        `   Acum: <b>${formatScore(earned)}/${formatScore(c.max_grade)}</b>` +
        (avg != null
          ? ` • Prom: ${formatScore(avg)} (${formatScore(evaluatedPct)}% eval.)`
          : " • Sin notas aún"),
    );
  }

  return lines.join("\n");
}
