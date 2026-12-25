import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/providers/auth_provider.dart';
import 'package:study_habit_app/providers/course_provider.dart';
import 'package:study_habit_app/providers/habit_provider.dart';
import 'package:study_habit_app/providers/pomodoro_provider.dart';
import 'package:study_habit_app/providers/telegram_provider.dart';
import 'package:study_habit_app/providers/theme_provider.dart';
import 'package:study_habit_app/screens/courses_calendar_screen.dart';
import 'package:study_habit_app/screens/dashboard_screen.dart';
import 'package:study_habit_app/screens/habits_screen.dart';
import 'package:study_habit_app/screens/pomodoro_screen.dart';
import 'package:study_habit_app/widgets/telegram_reminders_sheet.dart';
import 'package:study_habit_app/widgets/theme_picker_sheet.dart';

/// Contenedor principal con navegación adaptativa:
/// - Pantallas anchas (macOS): NavigationRail lateral fijo.
/// - Pantallas estrechas (iPhone): NavigationBar inferior.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;
  bool _initialLoadTriggered = false;

  static const List<_NavSection> _sections = [
    _NavSection(
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
    ),
    _NavSection(
      label: 'Cursos',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
    ),
    _NavSection(
      label: 'Hábitos',
      icon: Icons.check_circle_outline,
      selectedIcon: Icons.check_circle_rounded,
    ),
    _NavSection(
      label: 'Pomodoro',
      icon: Icons.timer_outlined,
      selectedIcon: Icons.timer_rounded,
    ),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialLoadTriggered) {
      _initialLoadTriggered = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _refreshAll());
    }
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      context.read<CourseProvider>().loadAll(),
      context.read<HabitProvider>().loadAll(),
      context.read<PomodoroProvider>().loadSessions(),
      context.read<TelegramProvider>().loadAll(),
    ]);
  }

  Future<void> _signOut() async {
    context.read<CourseProvider>().clear();
    context.read<HabitProvider>().clear();
    context.read<PomodoroProvider>().clear();
    context.read<TelegramProvider>().clear();
    await context.read<AuthProvider>().signOut();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pomodoro = context.watch<PomodoroProvider>();
    final themeLabel = context.select<ThemeProvider, String>(
      (p) => p.selectedThemeLabel,
    );
    final isLoadingAny = context.select<CourseProvider, bool>(
          (p) => p.isLoading,
        ) ||
        context.select<HabitProvider, bool>((p) => p.isLoading) ||
        context.select<PomodoroProvider, bool>((p) => p.isLoading);

    // Mostrar notificación al completarse una sesión Pomodoro sin importar la pestaña activa.
    final notice = pomodoro.lastSavedNotice;
    if (notice != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        pomodoro.consumeSavedNotice();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(notice)),
        );
      });
    }

    final pages = [
      DashboardScreen(
        onNavigateToTab: (idx) => setState(() => _selectedIndex = idx),
      ),
      const CoursesCalendarScreen(),
      const HabitsScreen(),
      const PomodoroScreen(),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final useRail = constraints.maxWidth >= 720;

        if (useRail) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  extended: constraints.maxWidth >= 1060,
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (index) {
                    setState(() => _selectedIndex = index);
                  },
                  leading: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Icon(
                      Icons.auto_stories_rounded,
                      size: 28,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Sincronizar ahora',
                              onPressed: isLoadingAny ? null : _refreshAll,
                              icon: isLoadingAny
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.sync_rounded),
                            ),
                            IconButton(
                              tooltip: 'Telegram y recordatorios',
                              onPressed: () =>
                                  TelegramRemindersSheet.show(context),
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Temas de apariencia ($themeLabel)',
                              onPressed: () => ThemePickerSheet.show(context),
                              icon: const Icon(Icons.palette_outlined),
                            ),
                            IconButton(
                              tooltip: 'Cerrar sesión',
                              onPressed: _signOut,
                              icon: const Icon(Icons.logout_rounded),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  destinations: _sections
                      .map(
                        (s) => NavigationRailDestination(
                          icon: Icon(s.icon),
                          selectedIcon: Icon(s.selectedIcon),
                          label: Text(s.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(
                  child: IndexedStack(
                    index: _selectedIndex,
                    children: pages,
                  ),
                ),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(_sections[_selectedIndex].label),
            actions: [
              IconButton(
                tooltip: 'Sincronizar',
                onPressed: isLoadingAny ? null : _refreshAll,
                icon: isLoadingAny
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.sync_rounded),
              ),
              IconButton(
                tooltip: 'Telegram y recordatorios',
                onPressed: () => TelegramRemindersSheet.show(context),
                icon: const Icon(Icons.notifications_active_outlined),
              ),
              IconButton(
                tooltip: 'Temas de apariencia ($themeLabel)',
                onPressed: () => ThemePickerSheet.show(context),
                icon: const Icon(Icons.palette_outlined),
              ),
              IconButton(
                tooltip: 'Cerrar sesión',
                onPressed: _signOut,
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
          body: IndexedStack(
            index: _selectedIndex,
            children: pages,
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) {
              setState(() => _selectedIndex = index);
            },
            destinations: _sections
                .map(
                  (s) => NavigationDestination(
                    icon: Icon(s.icon),
                    selectedIcon: Icon(s.selectedIcon),
                    label: s.label,
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }
}

class _NavSection {
  const _NavSection({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
