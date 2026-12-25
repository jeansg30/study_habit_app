import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/course_rubric.dart';
import 'package:study_habit_app/models/deliverable.dart';
import 'package:study_habit_app/models/habit.dart';
import 'package:study_habit_app/models/habit_log.dart';
import 'package:study_habit_app/models/institution.dart';
import 'package:study_habit_app/models/pomodoro_session.dart';
import 'package:study_habit_app/models/reminder.dart';
import 'package:study_habit_app/models/telegram_link.dart';

/// Servicio centralizado para autenticación y operaciones CRUD en Supabase.
class SupabaseService {
  SupabaseService({SupabaseClient? client}) : _overrideClient = client;

  final SupabaseClient? _overrideClient;

  SupabaseClient get _client => _overrideClient ?? Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  String get _requireUserId {
    final user = currentUser;
    if (user == null) {
      throw StateError('No hay una sesión activa en Supabase.');
    }
    return user.id;
  }

  // ---------------------------------------------------------------------------
  // Autenticación
  // ---------------------------------------------------------------------------

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    return _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) {
    return _client.auth.signUp(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  // ---------------------------------------------------------------------------
  // Instituciones educativas
  // ---------------------------------------------------------------------------

  Future<List<Institution>> fetchInstitutions() async {
    final userId = _requireUserId;
    final rows = await _client
        .from('institutions')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: true);
    return (rows as List<dynamic>)
        .map((row) => Institution.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Institution> createInstitution({
    required String name,
    required String shortName,
    required String termLabel,
    required String colorHex,
    required double maxGrade,
    required double minPassingGrade,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('institutions')
        .insert({
          'user_id': userId,
          'name': name.trim(),
          'short_name': shortName.trim(),
          'term_label': termLabel.trim(),
          'color_hex': colorHex,
          'max_grade': maxGrade,
          'min_passing_grade': minPassingGrade,
        })
        .select()
        .single();
    return Institution.fromMap(row);
  }

  Future<Institution> updateInstitution(Institution institution) async {
    final userId = _requireUserId;
    final row = await _client
        .from('institutions')
        .update(institution.toUpdateMap())
        .eq('id', institution.id)
        .eq('user_id', userId)
        .select()
        .single();
    return Institution.fromMap(row);
  }

  Future<void> deleteInstitution(String institutionId) async {
    final userId = _requireUserId;
    await _client
        .from('institutions')
        .delete()
        .eq('id', institutionId)
        .eq('user_id', userId);
  }

  // ---------------------------------------------------------------------------
  // Cursos
  // ---------------------------------------------------------------------------

  Future<List<Course>> fetchCourses() async {
    final userId = _requireUserId;
    final rows = await _client
        .from('courses')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: true);
    return (rows as List<dynamic>)
        .map((row) => Course.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Course> createCourse({
    required String name,
    required String colorHex,
    String? institutionId,
    double maxGrade = 100.0,
    double minPassingGrade = 70.0,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('courses')
        .insert({
          'user_id': userId,
          'institution_id': institutionId,
          'name': name.trim(),
          'color_hex': colorHex,
          'max_grade': maxGrade,
          'min_passing_grade': minPassingGrade,
        })
        .select()
        .single();
    return Course.fromMap(row);
  }

  Future<Course> updateCourse(Course course) async {
    final userId = _requireUserId;
    final row = await _client
        .from('courses')
        .update(course.toUpdateMap())
        .eq('id', course.id)
        .eq('user_id', userId)
        .select()
        .single();
    return Course.fromMap(row);
  }

  Future<void> deleteCourse(String courseId) async {
    final userId = _requireUserId;
    await _client
        .from('courses')
        .delete()
        .eq('id', courseId)
        .eq('user_id', userId);
  }

  // ---------------------------------------------------------------------------
  // Rubros de malla curricular (course_rubrics)
  // ---------------------------------------------------------------------------

  Future<List<CourseRubric>> fetchCourseRubrics() async {
    final userId = _requireUserId;
    final rows = await _client
        .from('course_rubrics')
        .select()
        .eq('user_id', userId)
        .order('sort_order', ascending: true)
        .order('created_at', ascending: true);
    return (rows as List<dynamic>)
        .map((row) => CourseRubric.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<CourseRubric> createCourseRubric({
    required String courseId,
    required String name,
    required double weightPercent,
    int sortOrder = 0,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('course_rubrics')
        .insert({
          'user_id': userId,
          'course_id': courseId,
          'name': name.trim(),
          'weight_percent': weightPercent,
          'sort_order': sortOrder,
        })
        .select()
        .single();
    return CourseRubric.fromMap(row);
  }

  Future<CourseRubric> updateCourseRubric(CourseRubric rubric) async {
    final userId = _requireUserId;
    final row = await _client
        .from('course_rubrics')
        .update(rubric.toUpdateMap())
        .eq('id', rubric.id)
        .eq('user_id', userId)
        .select()
        .single();
    return CourseRubric.fromMap(row);
  }

  Future<void> deleteCourseRubric(String rubricId) async {
    final userId = _requireUserId;
    await _client
        .from('course_rubrics')
        .delete()
        .eq('id', rubricId)
        .eq('user_id', userId);
  }

  // ---------------------------------------------------------------------------
  // Entregables
  // ---------------------------------------------------------------------------

  Future<List<Deliverable>> fetchDeliverables() async {
    final userId = _requireUserId;
    final rows = await _client
        .from('deliverables')
        .select()
        .eq('user_id', userId)
        .order('due_date', ascending: true)
        .order('created_at', ascending: true);
    return (rows as List<dynamic>)
        .map((row) => Deliverable.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Deliverable> createDeliverable({
    required String courseId,
    String? rubricId,
    required String title,
    required String description,
    required DateTime dueDate,
    double? grade,
    bool isCompleted = false,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('deliverables')
        .insert({
          'user_id': userId,
          'course_id': courseId,
          'rubric_id': rubricId,
          'title': title.trim(),
          'description': description.trim(),
          'due_date': AppDateUtils.toIsoDate(dueDate),
          'grade': grade,
          'is_completed': isCompleted,
        })
        .select()
        .single();
    return Deliverable.fromMap(row);
  }

  Future<Deliverable> updateDeliverable(Deliverable deliverable) async {
    final userId = _requireUserId;
    final row = await _client
        .from('deliverables')
        .update(deliverable.toUpdateMap())
        .eq('id', deliverable.id)
        .eq('user_id', userId)
        .select()
        .single();
    return Deliverable.fromMap(row);
  }

  Future<void> deleteDeliverable(String deliverableId) async {
    final userId = _requireUserId;
    await _client
        .from('deliverables')
        .delete()
        .eq('id', deliverableId)
        .eq('user_id', userId);
  }

  // ---------------------------------------------------------------------------
  // Hábitos y registros diarios
  // ---------------------------------------------------------------------------

  Future<List<Habit>> fetchHabits() async {
    final userId = _requireUserId;
    final rows = await _client
        .from('habits')
        .select()
        .eq('user_id', userId)
        .order('created_at', ascending: true);
    return (rows as List<dynamic>)
        .map((row) => Habit.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Habit> createHabit({
    required String name,
    required String colorHex,
    required int targetCount,
    required String unit,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('habits')
        .insert({
          'user_id': userId,
          'name': name.trim(),
          'color_hex': colorHex,
          'target_count': targetCount,
          'unit': unit.trim().isEmpty ? 'veces' : unit.trim(),
        })
        .select()
        .single();
    return Habit.fromMap(row);
  }

  Future<Habit> updateHabit(Habit habit) async {
    final userId = _requireUserId;
    final row = await _client
        .from('habits')
        .update(habit.toUpdateMap())
        .eq('id', habit.id)
        .eq('user_id', userId)
        .select()
        .single();
    return Habit.fromMap(row);
  }

  Future<void> deleteHabit(String habitId) async {
    final userId = _requireUserId;
    await _client
        .from('habits')
        .delete()
        .eq('id', habitId)
        .eq('user_id', userId);
  }

  Future<List<HabitLog>> fetchHabitLogs({DateTime? since}) async {
    final userId = _requireUserId;
    var query = _client.from('habit_logs').select().eq('user_id', userId);
    if (since != null) {
      query = query.gte('log_date', AppDateUtils.toIsoDate(since));
    }
    final rows = await query.order('log_date', ascending: false);
    return (rows as List<dynamic>)
        .map((row) => HabitLog.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<HabitLog> upsertHabitLog({
    required String habitId,
    required DateTime logDate,
    required int currentCount,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('habit_logs')
        .upsert(
          {
            'user_id': userId,
            'habit_id': habitId,
            'log_date': AppDateUtils.toIsoDate(logDate),
            'current_count': currentCount < 0 ? 0 : currentCount,
          },
          onConflict: 'habit_id,log_date',
        )
        .select()
        .single();
    return HabitLog.fromMap(row);
  }

  // ---------------------------------------------------------------------------
  // Sesiones Pomodoro
  // ---------------------------------------------------------------------------

  Future<List<PomodoroSession>> fetchPomodoroSessions({DateTime? since}) async {
    final userId = _requireUserId;
    var query =
        _client.from('pomodoro_sessions').select().eq('user_id', userId);
    if (since != null) {
      query = query.gte('completed_at', since.toUtc().toIso8601String());
    }
    final rows = await query.order('completed_at', ascending: false);
    return (rows as List<dynamic>)
        .map((row) => PomodoroSession.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<PomodoroSession> createPomodoroSession({
    required int durationMinutes,
    String? courseId,
    String? habitId,
    DateTime? completedAt,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('pomodoro_sessions')
        .insert({
          'user_id': userId,
          'duration_minutes': durationMinutes,
          'course_id': courseId,
          'habit_id': habitId,
          'completed_at': (completedAt ?? DateTime.now()).toUtc().toIso8601String(),
        })
        .select()
        .single();
    return PomodoroSession.fromMap(row);
  }

  // ---------------------------------------------------------------------------
  // Bot de Telegram (vinculación y preferencias)
  // ---------------------------------------------------------------------------

  Future<TelegramLink?> fetchTelegramLink() async {
    final userId = _requireUserId;
    final row = await _client
        .from('telegram_links')
        .select()
        .eq('user_id', userId)
        .maybeSingle();
    if (row == null) return null;
    return TelegramLink.fromMap(row);
  }

  Future<TelegramLink> upsertTelegramSettings({
    required String timezone,
    required String morningTime,
    required String eveningTime,
    required List<int> deliverableAlertDays,
    required bool isEnabled,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('telegram_links')
        .upsert(
          {
            'user_id': userId,
            'timezone': timezone,
            'morning_time': morningTime,
            'evening_time': eveningTime,
            'deliverable_alert_days': deliverableAlertDays,
            'is_enabled': isEnabled,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          onConflict: 'user_id',
        )
        .select()
        .single();
    return TelegramLink.fromMap(row);
  }

  Future<TelegramLink> saveTelegramLinkCode({
    required String code,
    required DateTime expiresAt,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('telegram_links')
        .upsert(
          {
            'user_id': userId,
            'link_code': code,
            'link_code_expires_at': expiresAt.toUtc().toIso8601String(),
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          },
          onConflict: 'user_id',
        )
        .select()
        .single();
    return TelegramLink.fromMap(row);
  }

  Future<TelegramLink> disconnectTelegram() async {
    final userId = _requireUserId;
    final row = await _client
        .from('telegram_links')
        .update({
          'telegram_chat_id': null,
          'telegram_username': '',
          'link_code': null,
          'link_code_expires_at': null,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('user_id', userId)
        .select()
        .single();
    return TelegramLink.fromMap(row);
  }

  // ---------------------------------------------------------------------------
  // Recordatorios libres
  // ---------------------------------------------------------------------------

  Future<List<Reminder>> fetchReminders() async {
    final userId = _requireUserId;
    final rows = await _client
        .from('reminders')
        .select()
        .eq('user_id', userId)
        .order('remind_at', ascending: true);
    return (rows as List<dynamic>)
        .map((row) => Reminder.fromMap(row as Map<String, dynamic>))
        .toList();
  }

  Future<Reminder> createReminder({
    required String title,
    required String notes,
    required DateTime remindAt,
  }) async {
    final userId = _requireUserId;
    final row = await _client
        .from('reminders')
        .insert({
          'user_id': userId,
          'title': title.trim(),
          'notes': notes.trim(),
          'remind_at': remindAt.toUtc().toIso8601String(),
          'is_completed': false,
        })
        .select()
        .single();
    return Reminder.fromMap(row);
  }

  Future<Reminder> updateReminder(Reminder reminder) async {
    final userId = _requireUserId;
    final row = await _client
        .from('reminders')
        .update(reminder.toUpdateMap())
        .eq('id', reminder.id)
        .eq('user_id', userId)
        .select()
        .single();
    return Reminder.fromMap(row);
  }

  Future<void> deleteReminder(String reminderId) async {
    final userId = _requireUserId;
    await _client
        .from('reminders')
        .delete()
        .eq('id', reminderId)
        .eq('user_id', userId);
  }
}
