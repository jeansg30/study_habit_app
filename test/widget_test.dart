import 'package:flutter_test/flutter_test.dart';

import 'package:study_habit_app/config/app_theme.dart';
import 'package:study_habit_app/main.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/models/course_rubric.dart';
import 'package:study_habit_app/models/deliverable.dart';
import 'package:study_habit_app/models/reminder.dart';
import 'package:study_habit_app/models/telegram_link.dart';

void main() {
  testWidgets('Muestra pantalla de configuración cuando falta .env', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StudyHabitApp(isSupabaseConfigured: false));
    expect(find.text('Configura Supabase para continuar'), findsOneWidget);
  });

  test('La galería contiene 7 temas curados con IDs únicos', () {
    expect(AppTheme.presets.length, 7);
    final ids = AppTheme.presets.map((p) => p.id).toSet();
    expect(ids.length, 7);
  });

  test('CourseEvaluationSummary calcula acumulado, promedio y nota necesaria', () {
    final now = DateTime(2026, 12, 22);
    final course = Course(
      id: 'c1',
      userId: 'u1',
      name: 'Cálculo I',
      colorHex: '#4F46E5',
      maxGrade: 100,
      minPassingGrade: 70,
      createdAt: now,
    );
    final rubrics = [
      CourseRubric(
        id: 'r1',
        userId: 'u1',
        courseId: 'c1',
        name: 'Parciales',
        weightPercent: 40,
        sortOrder: 0,
        createdAt: now,
      ),
      CourseRubric(
        id: 'r2',
        userId: 'u1',
        courseId: 'c1',
        name: 'Proyecto',
        weightPercent: 60,
        sortOrder: 1,
        createdAt: now,
      ),
    ];
    final deliverables = [
      Deliverable(
        id: 'd1',
        userId: 'u1',
        courseId: 'c1',
        rubricId: 'r1',
        title: 'Parcial 1',
        description: '',
        dueDate: now,
        grade: 80,
        isCompleted: true,
        createdAt: now,
      ),
      Deliverable(
        id: 'd2',
        userId: 'u1',
        courseId: 'c1',
        rubricId: 'r1',
        title: 'Parcial 2',
        description: '',
        dueDate: now,
        grade: null,
        isCompleted: false,
        createdAt: now,
      ),
      Deliverable(
        id: 'd3',
        userId: 'u1',
        courseId: 'c1',
        rubricId: 'r2',
        title: 'Entrega final',
        description: '',
        dueDate: now,
        grade: null,
        isCompleted: false,
        createdAt: now,
      ),
    ];

    final summary = CourseEvaluationSummary.compute(
      course: course,
      rubrics: rubrics,
      deliverables: deliverables,
    );

    // Parcial 1 pesa 20% (mitad de 40%) con nota 80 => 16 puntos acumulados
    expect(summary.configuredWeightPercent, 100);
    expect(summary.evaluatedWeightPercent, closeTo(20, 0.001));
    expect(summary.accumulatedGrade, closeTo(16, 0.001));
    expect(summary.currentAverageOnEvaluated, closeTo(80, 0.001));
    expect(summary.remainingWeightPercent, closeTo(80, 0.001));
    expect(summary.alreadyPassed, isFalse);
    // Para llegar a 70 faltan 54 puntos en el 80% restante => 67.5
    expect(summary.neededAverageToPass, closeTo(67.5, 0.001));
    expect(summary.isAtRisk, isFalse);
  });

  test('TelegramLink valida vinculación y expiración de código', () {
    final unlinked = TelegramLink(
      userId: 'u1',
      linkCode: 'ABC234',
      linkCodeExpiresAt: DateTime.now().add(const Duration(minutes: 10)),
    );
    expect(unlinked.isLinked, isFalse);
    expect(unlinked.hasValidCode, isTrue);

    final expired = unlinked.copyWith(
      linkCodeExpiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
    );
    expect(expired.hasValidCode, isFalse);

    final linked = unlinked.copyWith(
      telegramChatId: 123456789,
      clearLinkCode: true,
    );
    expect(linked.isLinked, isTrue);
    expect(linked.hasValidCode, isFalse);
  });

  test('Reminder detecta correctamente si está atrasado', () {
    final now = DateTime.now();
    final overdue = Reminder(
      id: 'r1',
      userId: 'u1',
      title: 'Entregar ensayo',
      notes: '',
      remindAt: now.subtract(const Duration(hours: 1)),
      isCompleted: false,
      createdAt: now,
    );
    expect(overdue.isOverdue, isTrue);
    expect(overdue.copyWith(isCompleted: true).isOverdue, isFalse);
  });
}
