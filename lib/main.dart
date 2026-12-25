import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:study_habit_app/providers/auth_provider.dart';
import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/providers/habit_provider.dart';
import 'package:study_habit_app/providers/pomodoro_provider.dart';
import 'package:study_habit_app/providers/telegram_provider.dart';
import 'package:study_habit_app/providers/theme_provider.dart';
import 'package:study_habit_app/screens/auth_screen.dart';
import 'package:study_habit_app/screens/home_shell.dart';
import 'package:study_habit_app/screens/setup_required_screen.dart';
import 'package:study_habit_app/services/supabase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting('es', null);
  await initializeDateFormatting('es_ES', null);

  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    // Si no existe .env, se mostrará SetupRequiredScreen.
  }

  final supabaseUrl = dotenv.env['SUPABASE_URL']?.trim() ?? '';
  final supabaseAnonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim() ?? '';

  final isConfigured = supabaseUrl.isNotEmpty &&
      supabaseAnonKey.isNotEmpty &&
      !supabaseUrl.contains('tu-proyecto.supabase.co') &&
      !supabaseAnonKey.contains('tu-anon-key-aqui');

  if (isConfigured) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseAnonKey,
    );
  }

  runApp(StudyHabitApp(isSupabaseConfigured: isConfigured));
}

class StudyHabitApp extends StatelessWidget {
  const StudyHabitApp({
    super.key,
    required this.isSupabaseConfigured,
  });

  final bool isSupabaseConfigured;

  @override
  Widget build(BuildContext context) {
    final service = SupabaseService();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            service,
            listenToAuth: isSupabaseConfigured,
          ),
        ),
        ChangeNotifierProvider(create: (_) => CourseProvider(service)),
        ChangeNotifierProvider(create: (_) => HabitProvider(service)),
        ChangeNotifierProvider(create: (_) => PomodoroProvider(service)),
        ChangeNotifierProvider(create: (_) => TelegramProvider(service)),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return MaterialApp(
            title: 'Study & Habit',
            debugShowCheckedModeBanner: false,
            theme: themeProvider.lightTheme,
            darkTheme: themeProvider.darkTheme,
            themeMode: themeProvider.themeMode,
            locale: const Locale('es'),
            supportedLocales: const [
              Locale('es'),
              Locale('en'),
            ],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: isSupabaseConfigured
                ? const _AuthGate()
                : const SetupRequiredScreen(),
          );
        },
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.select<AuthProvider, bool>(
      (auth) => auth.isAuthenticated,
    );
    return isAuthenticated ? const HomeShell() : const AuthScreen();
  }
}
