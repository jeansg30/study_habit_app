import 'package:flutter/foundation.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/deliverable.dart';
import 'package:study_habit_app/services/supabase_service.dart';

/// Estado para cursos (nombre + color) y entregables en calendario.
class CourseProvider extends ChangeNotifier {
  CourseProvider(this._service);

  final SupabaseService _service;

  List<Course> _courses = [];
  List<Deliverable> _deliverables = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<Course> get courses => List.unmodifiable(_courses);
  List<Deliverable> get deliverables => List.unmodifiable(_deliverables);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Course? courseById(String? id) {
    if (id == null) return null;
    for (final course in _courses) {
      if (course.id == id) return course;
    }
    return null;
  }

  List<Deliverable> deliverablesForDay(DateTime day) {
    return _deliverables
        .where((d) => AppDateUtils.isSameDay(d.dueDate, day))
        .toList();
  }

  /// Cantidad de entregables pendientes dentro de la semana actual (lunes a domingo).
  int get pendingDeliverablesThisWeekCount {
    final now = DateTime.now();
    final weekStart = AppDateUtils.startOfWeek(now);
    final weekEnd = AppDateUtils.endOfWeek(now);

    return _deliverables.where((d) {
      if (d.isCompleted) return false;
      final date = AppDateUtils.dateOnly(d.dueDate);
      return !date.isBefore(weekStart) && !date.isAfter(weekEnd);
    }).length;
  }

  /// Próximos entregables sin completar (incluye atrasados recientes o desde hoy),
  /// ordenados por fecha ascendente.
  List<Deliverable> get upcomingDeliverables {
    final pending = _deliverables.where((d) => !d.isCompleted).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return pending;
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.fetchCourses(),
        _service.fetchDeliverables(),
      ]);
      _courses = results[0] as List<Course>;
      _deliverables = results[1] as List<Deliverable>;
    } catch (e) {
      _errorMessage = 'No se pudieron cargar cursos y entregables: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> addCourse({
    required String name,
    required String colorHex,
  }) async {
    try {
      final created = await _service.createCourse(
        name: name,
        colorHex: colorHex,
      );
      _courses = [..._courses, created];
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al crear el curso: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateCourse(Course course) async {
    try {
      final updated = await _service.updateCourse(course);
      _courses = _courses
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar el curso: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCourse(String courseId) async {
    try {
      await _service.deleteCourse(courseId);
      _courses = _courses.where((c) => c.id != courseId).toList();
      _deliverables =
          _deliverables.where((d) => d.courseId != courseId).toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al eliminar el curso: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> addDeliverable({
    required String courseId,
    required String title,
    required String description,
    required DateTime dueDate,
  }) async {
    try {
      final created = await _service.createDeliverable(
        courseId: courseId,
        title: title,
        description: description,
        dueDate: dueDate,
      );
      _deliverables = [..._deliverables, created]
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al agregar el entregable: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateDeliverable(Deliverable deliverable) async {
    try {
      final updated = await _service.updateDeliverable(deliverable);
      _deliverables = _deliverables
          .map((item) => item.id == updated.id ? updated : item)
          .toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar el entregable: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> toggleDeliverableCompleted(Deliverable deliverable) async {
    final index = _deliverables.indexWhere((d) => d.id == deliverable.id);
    if (index == -1) return false;

    final optimistic = deliverable.copyWith(
      isCompleted: !deliverable.isCompleted,
    );
    _deliverables[index] = optimistic;
    notifyListeners();

    try {
      final saved = await _service.updateDeliverable(optimistic);
      _deliverables[index] = saved;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _deliverables[index] = deliverable;
      _errorMessage = 'No se pudo actualizar el entregable: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteDeliverable(String deliverableId) async {
    try {
      await _service.deleteDeliverable(deliverableId);
      _deliverables =
          _deliverables.where((d) => d.id != deliverableId).toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al eliminar el entregable: $e';
      notifyListeners();
      return false;
    }
  }

  void clear() {
    _courses = [];
    _deliverables = [];
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
