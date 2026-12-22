import 'package:flutter_test/flutter_test.dart';

import 'package:study_habit_app/main.dart';

void main() {
  testWidgets('Muestra pantalla de configuración cuando falta .env', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StudyHabitApp(isSupabaseConfigured: false));
    expect(find.text('Configura Supabase para continuar'), findsOneWidget);
  });
}
