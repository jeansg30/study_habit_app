import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/reminder.dart';
import 'package:study_habit_app/providers/telegram_provider.dart';
import 'package:study_habit_app/widgets/empty_state.dart';

enum _SheetTab { reminders, telegram }

/// Hoja modal para gestionar recordatorios libres y la vinculación/horarios
/// del bot de Telegram.
class TelegramRemindersSheet extends StatefulWidget {
  const TelegramRemindersSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 680),
      builder: (_) => const FractionallySizedBox(
        heightFactor: 0.9,
        child: TelegramRemindersSheet(),
      ),
    );
  }

  @override
  State<TelegramRemindersSheet> createState() => _TelegramRemindersSheetState();
}

class _TelegramRemindersSheetState extends State<TelegramRemindersSheet> {
  _SheetTab _activeTab = _SheetTab.reminders;

  late bool _isEnabled;
  late String _morningTime;
  late String _eveningTime;
  late Set<int> _alertDays;
  bool _initializedFromLink = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedFromLink) {
      _initializedFromLink = true;
      final link = context.read<TelegramProvider>().link;
      _isEnabled = link?.isEnabled ?? true;
      _morningTime = link?.morningTime ?? '08:00';
      _eveningTime = link?.eveningTime ?? '20:30';
      _alertDays = Set<int>.from(link?.deliverableAlertDays ?? const [3, 1, 0]);
    }
  }

  TimeOfDay _parseTime(String hhmm) {
    final parts = hhmm.split(':');
    final h = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 8;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _formatTime(TimeOfDay tod) =>
      '${tod.hour.toString().padLeft(2, '0')}:${tod.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime({required bool isMorning}) async {
    final initial = _parseTime(isMorning ? _morningTime : _eveningTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
    );
    if (picked == null) return;
    setState(() {
      if (isMorning) {
        _morningTime = _formatTime(picked);
      } else {
        _eveningTime = _formatTime(picked);
      }
    });
  }

  Future<void> _saveSettings() async {
    final provider = context.read<TelegramProvider>();
    final ok = await provider.saveSettings(
      morningTime: _morningTime,
      eveningTime: _eveningTime,
      deliverableAlertDays: _alertDays.toList(),
      isEnabled: _isEnabled,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Configuración de Telegram guardada.'
              : (provider.errorMessage ?? 'No se pudo guardar.'),
        ),
      ),
    );
  }

  Future<void> _showNewReminderDialog() async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var selectedDate = AppDateUtils.dateOnly(
      DateTime.now().add(const Duration(days: 1)),
    );
    var selectedTime = const TimeOfDay(hour: 9, minute: 0);

    final result = await showDialog<
        ({String title, String notes, DateTime remindAt})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Nuevo recordatorio'),
          content: SizedBox(
            width: 390,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleCtrl,
                      autofocus: true,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: '¿Qué quieres recordar?',
                        hintText: 'Ej. Pagar matrícula, imprimir reporte',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Requerido' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: notesCtrl,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Notas (opcional)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: selectedDate,
                                firstDate: AppDateUtils.dateOnly(DateTime.now())
                                    .subtract(const Duration(days: 1)),
                                lastDate: DateTime(2035),
                                locale: const Locale('es'),
                              );
                              if (picked != null) {
                                setLocal(
                                  () => selectedDate =
                                      AppDateUtils.dateOnly(picked),
                                );
                              }
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Fecha',
                                suffixIcon: Icon(Icons.calendar_today, size: 18),
                              ),
                              child: Text(
                                AppDateUtils.formatShortDate(selectedDate),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: ctx,
                                initialTime: selectedTime,
                              );
                              if (picked != null) {
                                setLocal(() => selectedTime = picked);
                              }
                            },
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Hora',
                                suffixIcon: Icon(Icons.schedule, size: 18),
                              ),
                              child: Text(_formatTime(selectedTime)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final dt = DateTime(
                  selectedDate.year,
                  selectedDate.month,
                  selectedDate.day,
                  selectedTime.hour,
                  selectedTime.minute,
                );
                Navigator.of(ctx).pop((
                  title: titleCtrl.text.trim(),
                  notes: notesCtrl.text.trim(),
                  remindAt: dt,
                ));
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    titleCtrl.dispose();
    notesCtrl.dispose();

    if (result == null || !mounted) return;
    final ok = await context.read<TelegramProvider>().addReminder(
          title: result.title,
          notes: result.notes,
          remindAt: result.remindAt,
        );
    if (!ok && mounted) {
      final err = context.read<TelegramProvider>().errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<TelegramProvider>();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 10),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.notifications_active_outlined,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Telegram y recordatorios',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<_SheetTab>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: _SheetTab.reminders,
                      icon: const Icon(Icons.alarm_outlined, size: 18),
                      label: Text(
                        'Recordatorios (${provider.pendingRemindersCount})',
                      ),
                    ),
                    ButtonSegment(
                      value: _SheetTab.telegram,
                      icon: const Icon(Icons.send_outlined, size: 18),
                      label: Text(
                        provider.isLinked ? 'Bot ✓' : 'Bot Telegram',
                      ),
                    ),
                  ],
                  selected: {_activeTab},
                  onSelectionChanged: (sel) {
                    setState(() => _activeTab = sel.first);
                  },
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (provider.needsSchemaUpgrade)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.storage_outlined,
                          color: theme.colorScheme.onTertiaryContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Ejecuta el nuevo supabase_schema.sql en Supabase para habilitar las tablas telegram_links y reminders.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onTertiaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_activeTab == _SheetTab.reminders)
                _buildRemindersTab(theme, provider)
              else
                _buildTelegramTab(theme, provider),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRemindersTab(ThemeData theme, TelegramProvider provider) {
    final upcoming = provider.upcomingReminders;
    final completed = provider.completedReminders;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Próximos recordatorios',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            FilledButton.icon(
              onPressed: _showNewReminderDialog,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Nuevo'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (upcoming.isEmpty)
          Card(
            child: EmptyState(
              icon: Icons.alarm_add_outlined,
              title: 'Sin recordatorios pendientes',
              subtitle:
                  'Crea uno aquí o escríbele al bot: "Recuérdame pagar la matrícula mañana a las 10am".',
              actionLabel: 'Crear recordatorio',
              onAction: _showNewReminderDialog,
            ),
          )
        else
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: upcoming.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, idx) => _ReminderRow(
                reminder: upcoming[idx],
                onToggle: () => provider.toggleReminderCompleted(upcoming[idx]),
                onDelete: () => provider.deleteReminder(upcoming[idx].id),
              ),
            ),
          ),
        if (completed.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            'Completados (${completed.length})',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: completed.take(10).length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, idx) => _ReminderRow(
                reminder: completed[idx],
                onToggle: () =>
                    provider.toggleReminderCompleted(completed[idx]),
                onDelete: () => provider.deleteReminder(completed[idx].id),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTelegramTab(ThemeData theme, TelegramProvider provider) {
    final link = provider.link;
    final isLinked = link?.isLinked ?? false;
    final hasCode = link?.hasValidCode ?? false;

    const alertChoices = <({int days, String label})>[
      (days: 7, label: '7 días antes'),
      (days: 3, label: '3 días antes'),
      (days: 1, label: '1 día antes'),
      (days: 0, label: 'Mismo día'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Estado de vinculación
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (isLinked
                                ? const Color(0xFF10B981)
                                : theme.colorScheme.primary)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isLinked
                            ? Icons.check_circle_outline
                            : Icons.send_outlined,
                        color: isLinked
                            ? const Color(0xFF10B981)
                            : theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isLinked
                                ? 'Telegram conectado'
                                : 'Vincula tu bot de Telegram',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            isLinked
                                ? (link!.telegramUsername.isNotEmpty
                                    ? '@${link.telegramUsername}'
                                    : 'Chat ID ${link.telegramChatId}')
                                : 'Recibe avisos diarios y envía hábitos o tareas por chat.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isLinked)
                      TextButton(
                        onPressed: provider.isSaving
                            ? null
                            : provider.disconnectTelegram,
                        child: const Text('Desvincular'),
                      ),
                  ],
                ),
                if (!isLinked) ...[
                  const SizedBox(height: 14),
                  if (hasCode)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer
                            .withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Envía este comando a tu bot en Telegram:',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: SelectableText(
                                  '/vincular ${link!.linkCode}',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: () {
                                  Clipboard.setData(
                                    ClipboardData(
                                      text: '/vincular ${link.linkCode}',
                                    ),
                                  );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Comando copiado'),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.copy, size: 16),
                                label: const Text('Copiar'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: provider.isSaving
                        ? null
                        : () async {
                            await provider.generateLinkCode();
                          },
                    icon: const Icon(Icons.qr_code_2_outlined, size: 18),
                    label: Text(
                      hasCode
                          ? 'Generar nuevo código'
                          : 'Generar código de vinculación',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Horarios de recordatorios automáticos
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Horarios y alertas',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Recordatorios automáticos'),
                  subtitle: const Text('Zona horaria: America/Costa_Rica'),
                  value: _isEnabled,
                  onChanged: (v) => setState(() => _isEnabled = v),
                ),
                const Divider(height: 1),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.wb_sunny_outlined),
                  title: const Text('Resumen matutino'),
                  subtitle: const Text('Entregables, recordatorios y hábitos'),
                  trailing: Chip(label: Text(_morningTime)),
                  onTap: () => _pickTime(isMorning: true),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.nights_stay_outlined),
                  title: const Text('Recordatorio de hábitos'),
                  subtitle: const Text('Solo hábitos pendientes del día'),
                  trailing: Chip(label: Text(_eveningTime)),
                  onTap: () => _pickTime(isMorning: false),
                ),
                const SizedBox(height: 8),
                Text(
                  'Avisar sobre entregables:',
                  style: theme.textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: alertChoices.map((c) {
                    final selected = _alertDays.contains(c.days);
                    return FilterChip(
                      label: Text(c.label),
                      selected: selected,
                      onSelected: (on) {
                        setState(() {
                          if (on) {
                            _alertDays.add(c.days);
                          } else {
                            _alertDays.remove(c.days);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: provider.isSaving ? null : _saveSettings,
                    child: const Text('Guardar configuración'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Guía rápida de comandos y lenguaje natural
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cómo hablarle al bot',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '• /hoy — Resumen del día con botones\n'
                  '• /habitos — Sumar o completar hábitos\n'
                  '• /semana — Próximos 7 días\n'
                  '• /notas — Promedio por curso\n'
                  '• /recordatorios — Recordatorios activos\n'
                  '• Texto libre: "Tomé 2 vasos de agua", "Recuérdame pagar el alquiler el viernes a las 5pm"',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.reminder,
    required this.onToggle,
    required this.onDelete,
  });

  final Reminder reminder;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateText =
        DateFormat('EEE d MMM, HH:mm', 'es').format(reminder.remindAt);

    return ListTile(
      leading: Checkbox(
        value: reminder.isCompleted,
        onChanged: (_) => onToggle(),
      ),
      title: Text(
        reminder.title,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          decoration:
              reminder.isCompleted ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                dateText,
                style: TextStyle(
                  color: reminder.isOverdue ? theme.colorScheme.error : null,
                  fontWeight:
                      reminder.isOverdue ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              if (reminder.sentAt != null) ...[
                const SizedBox(width: 8),
                Text(
                  '• Enviado por Telegram',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF10B981),
                  ),
                ),
              ],
            ],
          ),
          if (reminder.notes.isNotEmpty)
            Text(
              reminder.notes,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
      trailing: IconButton(
        tooltip: 'Eliminar',
        onPressed: onDelete,
        icon: const Icon(Icons.delete_outline, size: 20),
      ),
    );
  }
}
