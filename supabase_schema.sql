-- =============================================================================
-- Study & Habit App - Esquema de Base de Datos para Supabase (PostgreSQL) v2
-- Copia y pega ESTE ARCHIVO COMPLETO en el SQL Editor de tu proyecto Supabase.
-- Es seguro ejecutarlo varias veces (idempotente y no destructivo).
-- =============================================================================

-- Habilitar extensión pgcrypto por si gen_random_uuid() no estuviera activa
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- -----------------------------------------------------------------------------
-- 1. Tabla: institutions (Instituciones educativas)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.institutions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (char_length(trim(name)) > 0),
  short_name TEXT NOT NULL DEFAULT '',
  term_label TEXT NOT NULL DEFAULT '',
  color_hex TEXT NOT NULL DEFAULT '#4F46E5',
  max_grade NUMERIC(6,2) NOT NULL DEFAULT 100 CHECK (max_grade > 0),
  min_passing_grade NUMERIC(6,2) NOT NULL DEFAULT 70 CHECK (min_passing_grade >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_institutions_user_id ON public.institutions (user_id);

ALTER TABLE public.institutions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own institutions" ON public.institutions;
CREATE POLICY "Users can view their own institutions"
  ON public.institutions FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own institutions" ON public.institutions;
CREATE POLICY "Users can insert their own institutions"
  ON public.institutions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own institutions" ON public.institutions;
CREATE POLICY "Users can update their own institutions"
  ON public.institutions FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own institutions" ON public.institutions;
CREATE POLICY "Users can delete their own institutions"
  ON public.institutions FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 2. Tabla: courses (Cursos con institución opcional y escala de calificación)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.courses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  institution_id UUID NULL REFERENCES public.institutions(id) ON DELETE SET NULL,
  name TEXT NOT NULL CHECK (char_length(trim(name)) > 0),
  color_hex TEXT NOT NULL DEFAULT '#4F46E5',
  max_grade NUMERIC(6,2) NOT NULL DEFAULT 100 CHECK (max_grade > 0),
  min_passing_grade NUMERIC(6,2) NOT NULL DEFAULT 70 CHECK (min_passing_grade >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Migración no destructiva si la tabla ya existía desde la v1
ALTER TABLE public.courses
  ADD COLUMN IF NOT EXISTS institution_id UUID NULL REFERENCES public.institutions(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS max_grade NUMERIC(6,2) NOT NULL DEFAULT 100 CHECK (max_grade > 0),
  ADD COLUMN IF NOT EXISTS min_passing_grade NUMERIC(6,2) NOT NULL DEFAULT 70 CHECK (min_passing_grade >= 0);

CREATE INDEX IF NOT EXISTS idx_courses_user_id ON public.courses (user_id);
CREATE INDEX IF NOT EXISTS idx_courses_institution_id ON public.courses (institution_id);

ALTER TABLE public.courses ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own courses" ON public.courses;
CREATE POLICY "Users can view their own courses"
  ON public.courses FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own courses" ON public.courses;
CREATE POLICY "Users can insert their own courses"
  ON public.courses FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own courses" ON public.courses;
CREATE POLICY "Users can update their own courses"
  ON public.courses FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own courses" ON public.courses;
CREATE POLICY "Users can delete their own courses"
  ON public.courses FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 3. Tabla: course_rubrics (Malla / rubros de evaluación por curso con %)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.course_rubrics (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  course_id UUID NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (char_length(trim(name)) > 0),
  weight_percent NUMERIC(5,2) NOT NULL CHECK (weight_percent > 0 AND weight_percent <= 100),
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_course_rubrics_course_id ON public.course_rubrics (course_id);
CREATE INDEX IF NOT EXISTS idx_course_rubrics_user_id ON public.course_rubrics (user_id);

ALTER TABLE public.course_rubrics ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own course rubrics" ON public.course_rubrics;
CREATE POLICY "Users can view their own course rubrics"
  ON public.course_rubrics FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own course rubrics" ON public.course_rubrics;
CREATE POLICY "Users can insert their own course rubrics"
  ON public.course_rubrics FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own course rubrics" ON public.course_rubrics;
CREATE POLICY "Users can update their own course rubrics"
  ON public.course_rubrics FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own course rubrics" ON public.course_rubrics;
CREATE POLICY "Users can delete their own course rubrics"
  ON public.course_rubrics FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 4. Tabla: deliverables (Entregables asociados a curso, rubro y nota opcional)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.deliverables (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  course_id UUID NOT NULL REFERENCES public.courses(id) ON DELETE CASCADE,
  rubric_id UUID NULL REFERENCES public.course_rubrics(id) ON DELETE SET NULL,
  title TEXT NOT NULL CHECK (char_length(trim(title)) > 0),
  description TEXT NOT NULL DEFAULT '',
  due_date DATE NOT NULL,
  grade NUMERIC(6,2) NULL,
  is_completed BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Migración no destructiva si la tabla ya existía desde la v1
ALTER TABLE public.deliverables
  ADD COLUMN IF NOT EXISTS rubric_id UUID NULL REFERENCES public.course_rubrics(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS grade NUMERIC(6,2) NULL;

CREATE INDEX IF NOT EXISTS idx_deliverables_user_due_date
  ON public.deliverables (user_id, due_date);
CREATE INDEX IF NOT EXISTS idx_deliverables_course_id
  ON public.deliverables (course_id);
CREATE INDEX IF NOT EXISTS idx_deliverables_rubric_id
  ON public.deliverables (rubric_id);

ALTER TABLE public.deliverables ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own deliverables" ON public.deliverables;
CREATE POLICY "Users can view their own deliverables"
  ON public.deliverables FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own deliverables" ON public.deliverables;
CREATE POLICY "Users can insert their own deliverables"
  ON public.deliverables FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own deliverables" ON public.deliverables;
CREATE POLICY "Users can update their own deliverables"
  ON public.deliverables FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own deliverables" ON public.deliverables;
CREATE POLICY "Users can delete their own deliverables"
  ON public.deliverables FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 5. Tabla: habits (Hábitos con meta diaria numérica y unidad)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.habits (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (char_length(trim(name)) > 0),
  color_hex TEXT NOT NULL DEFAULT '#10B981',
  target_count INTEGER NOT NULL DEFAULT 1 CHECK (target_count > 0),
  unit TEXT NOT NULL DEFAULT 'veces',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_habits_user_id ON public.habits (user_id);

ALTER TABLE public.habits ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own habits" ON public.habits;
CREATE POLICY "Users can view their own habits"
  ON public.habits FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own habits" ON public.habits;
CREATE POLICY "Users can insert their own habits"
  ON public.habits FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own habits" ON public.habits;
CREATE POLICY "Users can update their own habits"
  ON public.habits FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own habits" ON public.habits;
CREATE POLICY "Users can delete their own habits"
  ON public.habits FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 6. Tabla: habit_logs (Registro diario por hábito, único por habit_id y log_date)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.habit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  habit_id UUID NOT NULL REFERENCES public.habits(id) ON DELETE CASCADE,
  log_date DATE NOT NULL,
  current_count INTEGER NOT NULL DEFAULT 0 CHECK (current_count >= 0),
  CONSTRAINT habit_logs_habit_date_unique UNIQUE (habit_id, log_date)
);

CREATE INDEX IF NOT EXISTS idx_habit_logs_user_date
  ON public.habit_logs (user_id, log_date);

ALTER TABLE public.habit_logs ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own habit logs" ON public.habit_logs;
CREATE POLICY "Users can view their own habit logs"
  ON public.habit_logs FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own habit logs" ON public.habit_logs;
CREATE POLICY "Users can insert their own habit logs"
  ON public.habit_logs FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own habit logs" ON public.habit_logs;
CREATE POLICY "Users can update their own habit logs"
  ON public.habit_logs FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own habit logs" ON public.habit_logs;
CREATE POLICY "Users can delete their own habit logs"
  ON public.habit_logs FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 7. Tabla: pomodoro_sessions (Sesiones de enfoque vinculadas o libres)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.pomodoro_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  duration_minutes INTEGER NOT NULL CHECK (duration_minutes > 0),
  course_id UUID NULL REFERENCES public.courses(id) ON DELETE SET NULL,
  habit_id UUID NULL REFERENCES public.habits(id) ON DELETE SET NULL,
  completed_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_pomodoro_sessions_user_completed
  ON public.pomodoro_sessions (user_id, completed_at DESC);

ALTER TABLE public.pomodoro_sessions ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own pomodoro sessions" ON public.pomodoro_sessions;
CREATE POLICY "Users can view their own pomodoro sessions"
  ON public.pomodoro_sessions FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own pomodoro sessions" ON public.pomodoro_sessions;
CREATE POLICY "Users can insert their own pomodoro sessions"
  ON public.pomodoro_sessions FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own pomodoro sessions" ON public.pomodoro_sessions;
CREATE POLICY "Users can update their own pomodoro sessions"
  ON public.pomodoro_sessions FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own pomodoro sessions" ON public.pomodoro_sessions;
CREATE POLICY "Users can delete their own pomodoro sessions"
  ON public.pomodoro_sessions FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 8. Tabla: telegram_links (Vinculación del bot de Telegram y horarios)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.telegram_links (
  user_id UUID PRIMARY KEY DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  telegram_chat_id BIGINT NULL UNIQUE,
  telegram_username TEXT NOT NULL DEFAULT '',
  link_code TEXT NULL UNIQUE,
  link_code_expires_at TIMESTAMPTZ NULL,
  timezone TEXT NOT NULL DEFAULT 'America/Costa_Rica',
  morning_time TEXT NOT NULL DEFAULT '08:00',
  evening_time TEXT NOT NULL DEFAULT '20:30',
  deliverable_alert_days INTEGER[] NOT NULL DEFAULT ARRAY[3, 1, 0],
  is_enabled BOOLEAN NOT NULL DEFAULT true,
  last_morning_sent_date DATE NULL,
  last_evening_sent_date DATE NULL,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_telegram_links_chat_id
  ON public.telegram_links (telegram_chat_id);
CREATE INDEX IF NOT EXISTS idx_telegram_links_link_code
  ON public.telegram_links (link_code);

ALTER TABLE public.telegram_links ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own telegram link" ON public.telegram_links;
CREATE POLICY "Users can view their own telegram link"
  ON public.telegram_links FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own telegram link" ON public.telegram_links;
CREATE POLICY "Users can insert their own telegram link"
  ON public.telegram_links FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own telegram link" ON public.telegram_links;
CREATE POLICY "Users can update their own telegram link"
  ON public.telegram_links FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own telegram link" ON public.telegram_links;
CREATE POLICY "Users can delete their own telegram link"
  ON public.telegram_links FOR DELETE
  USING (auth.uid() = user_id);

-- -----------------------------------------------------------------------------
-- 9. Tabla: reminders (Recordatorios libres con fecha y hora para Telegram)
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.reminders (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL DEFAULT auth.uid() REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL CHECK (char_length(trim(title)) > 0),
  notes TEXT NOT NULL DEFAULT '',
  remind_at TIMESTAMPTZ NOT NULL,
  is_completed BOOLEAN NOT NULL DEFAULT false,
  sent_at TIMESTAMPTZ NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_reminders_user_remind_at
  ON public.reminders (user_id, remind_at);
CREATE INDEX IF NOT EXISTS idx_reminders_pending_due
  ON public.reminders (is_completed, sent_at, remind_at);

ALTER TABLE public.reminders ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view their own reminders" ON public.reminders;
CREATE POLICY "Users can view their own reminders"
  ON public.reminders FOR SELECT
  USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can insert their own reminders" ON public.reminders;
CREATE POLICY "Users can insert their own reminders"
  ON public.reminders FOR INSERT
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update their own reminders" ON public.reminders;
CREATE POLICY "Users can update their own reminders"
  ON public.reminders FOR UPDATE
  USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can delete their own reminders" ON public.reminders;
CREATE POLICY "Users can delete their own reminders"
  ON public.reminders FOR DELETE
  USING (auth.uid() = user_id);
