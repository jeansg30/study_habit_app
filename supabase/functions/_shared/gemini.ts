import { CourseRow, HabitRow } from "./telegram.ts";

export type GeminiAction =
  | "log_habit"
  | "create_habit"
  | "create_deliverable"
  | "create_reminder"
  | "complete_deliverable"
  | "show_today"
  | "show_week"
  | "show_habits"
  | "show_grades"
  | "show_reminders"
  | "unknown";

export interface ParsedIntent {
  action: GeminiAction;
  habit_id?: string | null;
  delta?: number | null;
  set_completed?: boolean | null;
  habit_name?: string | null;
  target_count?: number | null;
  unit?: string | null;
  course_id?: string | null;
  title?: string | null;
  description?: string | null;
  due_date?: string | null; // YYYY-MM-DD
  remind_at_local?: string | null; // YYYY-MM-DDTHH:MM
  relative_minutes?: number | null;
  deliverable_query?: string | null;
  reply_hint?: string | null;
}

const RESPONSE_SCHEMA = {
  type: "OBJECT",
  properties: {
    action: {
      type: "STRING",
      enum: [
        "log_habit",
        "create_habit",
        "create_deliverable",
        "create_reminder",
        "complete_deliverable",
        "show_today",
        "show_week",
        "show_habits",
        "show_grades",
        "show_reminders",
        "unknown",
      ],
    },
    habit_id: { type: "STRING", nullable: true },
    delta: { type: "INTEGER", nullable: true },
    set_completed: { type: "BOOLEAN", nullable: true },
    habit_name: { type: "STRING", nullable: true },
    target_count: { type: "INTEGER", nullable: true },
    unit: { type: "STRING", nullable: true },
    course_id: { type: "STRING", nullable: true },
    title: { type: "STRING", nullable: true },
    description: { type: "STRING", nullable: true },
    due_date: { type: "STRING", nullable: true },
    remind_at_local: { type: "STRING", nullable: true },
    relative_minutes: { type: "INTEGER", nullable: true },
    deliverable_query: { type: "STRING", nullable: true },
    reply_hint: { type: "STRING", nullable: true },
  },
  required: ["action"],
};

export async function parseUserIntentWithGemini(params: {
  text: string;
  apiKey: string;
  model?: string;
  todayIso: string;
  hhmm: string;
  weekdayEs: string;
  timeZone: string;
  courses: CourseRow[];
  habits: HabitRow[];
}): Promise<ParsedIntent | null> {
  const {
    text,
    apiKey,
    model = "gemini-3.5-flash-lite",
    todayIso,
    hhmm,
    weekdayEs,
    timeZone,
    courses,
    habits,
  } = params;

  if (!apiKey.trim()) return null;

  const coursesList = courses.length > 0
    ? courses.map((c) => `- id: "${c.id}", nombre: "${c.name}"`).join("\n")
    : "(ninguno)";
  const habitsList = habits.length > 0
    ? habits
      .map(
        (h) =>
          `- id: "${h.id}", nombre: "${h.name}", meta: ${h.target_count} ${h.unit}`,
      )
      .join("\n")
    : "(ninguno)";

  const systemPrompt = `Eres el asistente de Study & Habit en Telegram. Interpreta el mensaje del usuario en español y devuelve SOLO JSON según el esquema.
Contexto actual:
- Fecha local: ${todayIso} (${weekdayEs})
- Hora local: ${hhmm}
- Zona horaria: ${timeZone}

Cursos del usuario:
${coursesList}

Hábitos del usuario:
${habitsList}

Reglas:
- Si el usuario reporta avance en un hábito existente (ej. "tomé 2 vasos de agua", "leí 10 páginas", "ya hice ejercicio"), usa action="log_habit", habit_id exacto de la lista, y delta (entero positivo) o set_completed=true.
- Si quiere crear un hábito nuevo, usa action="create_habit" con habit_name, target_count (default 1) y unit (default "veces").
- Si menciona una tarea/examen/proyecto/entregable de un curso, usa action="create_deliverable" con course_id (si coincide con un curso), title y due_date en formato YYYY-MM-DD.
- Si pide que le recuerdes algo en una fecha/hora (recordatorio libre, no necesariamente de un curso):
  - Si es tiempo relativo (ej. "en 10 minutos", "en 2 horas", "en media hora"), usa action="create_reminder" con title y relative_minutes (entero positivo en minutos).
  - Si es fecha/hora específica (ej. "mañana a las 10am", "el viernes a las 5pm"), usa action="create_reminder" con title y remind_at_local en formato YYYY-MM-DDTHH:MM (si no indica hora, usa 09:00; calcula la fecha correcta desde ${todayIso}).
- Si dice que ya entregó/completó una tarea/entregable, usa action="complete_deliverable" con deliverable_query.
- Si pregunta qué tiene hoy/mañana, semana, hábitos, notas o recordatorios, usa la acción show_* correspondiente.
- Si no está claro, usa action="unknown" y un breve reply_hint en español.`;

  const candidates = Array.from(
    new Set([model, "gemini-3.5-flash", "gemini-3.1-flash-lite"]),
  );

  for (const currentModel of candidates) {
    const endpoint =
      `https://generativelanguage.googleapis.com/v1beta/models/${currentModel}:generateContent?key=${encodeURIComponent(apiKey)}`;

    try {
      const res = await fetch(endpoint, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          systemInstruction: {
            parts: [{ text: systemPrompt }],
          },
          contents: [
            {
              role: "user",
              parts: [{ text }],
            },
          ],
          generationConfig: {
            temperature: 0.1,
            responseMimeType: "application/json",
            responseSchema: RESPONSE_SCHEMA,
          },
        }),
      });

      if (!res.ok) {
        const errBody = await res.text();
        console.error(`Gemini API error (${currentModel}):`, res.status, errBody);
        if (
          res.status === 429 ||
          res.status === 500 ||
          res.status === 502 ||
          res.status === 503 ||
          res.status === 504
        ) {
          continue;
        }
        return null;
      }

      const data = await res.json();
      const rawJson = data?.candidates?.[0]?.content?.parts?.[0]?.text;
      if (typeof rawJson !== "string" || !rawJson.trim()) continue;
      return JSON.parse(rawJson) as ParsedIntent;
    } catch (err) {
      console.error(`Gemini parse failed (${currentModel}):`, err);
      continue;
    }
  }

  return null;
}
