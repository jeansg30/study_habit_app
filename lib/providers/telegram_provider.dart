import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:study_habit_app/models/reminder.dart';
import 'package:study_habit_app/models/telegram_link.dart';
import 'package:study_habit_app/services/supabase_service.dart';

/// Estado para la vinculación del bot de Telegram y los recordatorios libres.
class TelegramProvider extends ChangeNotifier {
  TelegramProvider(this._service);

  final SupabaseService _service;

  TelegramLink? _link;
  List<Reminder> _reminders = [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _needsSchemaUpgrade = false;
  String? _errorMessage;

  TelegramLink? get link => _link;
  List<Reminder> get reminders => List.unmodifiable(_reminders);
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get needsSchemaUpgrade => _needsSchemaUpgrade;
  String? get errorMessage => _errorMessage;

  bool get isLinked => _link?.isLinked ?? false;

  List<Reminder> get upcomingReminders => _reminders
      .where((r) => !r.isCompleted)
      .toList()
    ..sort((a, b) => a.remindAt.compareTo(b.remindAt));

  List<Reminder> get completedReminders => _reminders
      .where((r) => r.isCompleted)
      .toList()
    ..sort((a, b) => b.remindAt.compareTo(a.remindAt));

  int get pendingRemindersCount => upcomingReminders.length;

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.fetchTelegramLink(),
        _service.fetchReminders(),
      ]);
      _link = results[0] as TelegramLink?;
      _reminders = results[1] as List<Reminder>;
      _needsSchemaUpgrade = false;
    } on PostgrestException catch (_) {
      _needsSchemaUpgrade = true;
      _link = null;
      _reminders = [];
    } catch (e) {
      _errorMessage = 'No se pudo cargar la configuración de Telegram: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Genera un código aleatorio de 6 caracteres (sin 0/O/1/I) válido 15 min.
  static String createLinkCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(6, (_) => alphabet[random.nextInt(alphabet.length)])
        .join();
  }

  Future<String?> generateLinkCode() async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final code = createLinkCode();
      final expiresAt = DateTime.now().add(const Duration(minutes: 15));
      _link = await _service.saveTelegramLinkCode(
        code: code,
        expiresAt: expiresAt,
      );
      _needsSchemaUpgrade = false;
      return code;
    } on PostgrestException catch (e) {
      _errorMessage = e.message;
      return null;
    } catch (e) {
      _errorMessage = 'Error al generar el código: $e';
      return null;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> saveSettings({
    required String morningTime,
    required String eveningTime,
    required List<int> deliverableAlertDays,
    required bool isEnabled,
    String? timezone,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final sortedDays = [...deliverableAlertDays]..sort((a, b) => b.compareTo(a));
      _link = await _service.upsertTelegramSettings(
        timezone: timezone ?? _link?.timezone ?? 'America/Costa_Rica',
        morningTime: morningTime,
        eveningTime: eveningTime,
        deliverableAlertDays: sortedDays,
        isEnabled: isEnabled,
      );
      _needsSchemaUpgrade = false;
      return true;
    } on PostgrestException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Error al guardar configuración: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> disconnectTelegram() async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _link = await _service.disconnectTelegram();
      return true;
    } catch (e) {
      _errorMessage = 'No se pudo desvincular Telegram: $e';
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<bool> addReminder({
    required String title,
    required String notes,
    required DateTime remindAt,
  }) async {
    try {
      final created = await _service.createReminder(
        title: title,
        notes: notes,
        remindAt: remindAt,
      );
      _reminders = [..._reminders, created]
        ..sort((a, b) => a.remindAt.compareTo(b.remindAt));
      _errorMessage = null;
      _needsSchemaUpgrade = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al crear el recordatorio: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleReminderCompleted(Reminder reminder) async {
    final idx = _reminders.indexWhere((r) => r.id == reminder.id);
    if (idx == -1) return false;

    final optimistic = reminder.copyWith(isCompleted: !reminder.isCompleted);
    _reminders[idx] = optimistic;
    notifyListeners();

    try {
      final saved = await _service.updateReminder(optimistic);
      _reminders[idx] = saved;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _reminders[idx] = reminder;
      _errorMessage = 'No se pudo actualizar el recordatorio: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteReminder(String reminderId) async {
    try {
      await _service.deleteReminder(reminderId);
      _reminders = _reminders.where((r) => r.id != reminderId).toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'No se pudo eliminar el recordatorio: $e';
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _link = null;
    _reminders = [];
    _needsSchemaUpgrade = false;
    _errorMessage = null;
    _isLoading = false;
    _isSaving = false;
    notifyListeners();
  }
}
