import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:study_habit_app/config/date_utils.dart';
import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/course_evaluation_summary.dart';
import 'package:study_habit_app/models/course_rubric.dart';
import 'package:study_habit_app/models/deliverable.dart';
import 'package:study_habit_app/models/institution.dart';
import 'package:study_habit_app/services/supabase_service.dart';

/// Valor especial del filtro para mostrar cursos sin institución asignada.
const String kNoInstitutionFilter = '__none__';

/// Estado para instituciones, cursos, mallas curriculares (rubros),
/// entregables, calificaciones y analíticas académicas.
class CourseProvider extends ChangeNotifier {
  CourseProvider(this._service);

  final SupabaseService _service;

  List<Institution> _institutions = [];
  List<Course> _courses = [];
  List<CourseRubric> _rubrics = [];
  List<Deliverable> _deliverables = [];
  String? _selectedInstitutionFilter;
  bool _isLoading = false;
  bool _needsSchemaUpgrade = false;
  String? _errorMessage;

  List<Institution> get institutions => List.unmodifiable(_institutions);
  List<Course> get courses => List.unmodifiable(_courses);
  List<CourseRubric> get rubrics => List.unmodifiable(_rubrics);
  List<Deliverable> get deliverables => List.unmodifiable(_deliverables);
  String? get selectedInstitutionFilter => _selectedInstitutionFilter;
  bool get isLoading => _isLoading;
  bool get needsSchemaUpgrade => _needsSchemaUpgrade;
  String? get errorMessage => _errorMessage;

  bool get hasUnassignedCourses =>
      _courses.any((c) => c.institutionId == null);

  /// Cursos filtrados por la institución actualmente seleccionada.
  List<Course> get filteredCourses {
    final filter = _selectedInstitutionFilter;
    if (filter == null) return List.unmodifiable(_courses);
    if (filter == kNoInstitutionFilter) {
      return _courses.where((c) => c.institutionId == null).toList();
    }
    return _courses.where((c) => c.institutionId == filter).toList();
  }

  Set<String> get filteredCourseIds =>
      filteredCourses.map((c) => c.id).toSet();

  /// Entregables correspondientes a los cursos del filtro activo.
  List<Deliverable> get filteredDeliverables {
    if (_selectedInstitutionFilter == null) {
      return List.unmodifiable(_deliverables);
    }
    final allowedIds = filteredCourseIds;
    return _deliverables
        .where((d) => allowedIds.contains(d.courseId))
        .toList();
  }

  void setInstitutionFilter(String? value) {
    if (_selectedInstitutionFilter == value) return;
    _selectedInstitutionFilter = value;
    notifyListeners();
  }

  Institution? institutionById(String? id) {
    if (id == null) return null;
    for (final inst in _institutions) {
      if (inst.id == id) return inst;
    }
    return null;
  }

  List<Course> coursesForInstitution(String? institutionId) {
    return _courses.where((c) => c.institutionId == institutionId).toList();
  }

  Course? courseById(String? id) {
    if (id == null) return null;
    for (final course in _courses) {
      if (course.id == id) return course;
    }
    return null;
  }

  CourseRubric? rubricById(String? id) {
    if (id == null) return null;
    for (final rubric in _rubrics) {
      if (rubric.id == id) return rubric;
    }
    return null;
  }

  List<CourseRubric> rubricsForCourse(String courseId) {
    final items = _rubrics.where((r) => r.courseId == courseId).toList()
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        if (byOrder != 0) return byOrder;
        return a.createdAt.compareTo(b.createdAt);
      });
    return items;
  }

  List<Deliverable> deliverablesForCourse(String courseId) {
    return _deliverables.where((d) => d.courseId == courseId).toList();
  }

  CourseEvaluationSummary evaluationForCourse(Course course) {
    return CourseEvaluationSummary.compute(
      course: course,
      rubrics: rubricsForCourse(course.id),
      deliverables: deliverablesForCourse(course.id),
    );
  }

  List<Deliverable> deliverablesForDay(DateTime day, {bool filtered = true}) {
    final source = filtered ? filteredDeliverables : _deliverables;
    return source.where((d) => AppDateUtils.isSameDay(d.dueDate, day)).toList();
  }

  /// Cantidad de entregables pendientes dentro de la semana actual (lunes a domingo).
  int get pendingDeliverablesThisWeekCount {
    final now = DateTime.now();
    final weekStart = AppDateUtils.startOfWeek(now);
    final weekEnd = AppDateUtils.endOfWeek(now);

    return filteredDeliverables.where((d) {
      if (d.isCompleted) return false;
      final date = AppDateUtils.dateOnly(d.dueDate);
      return !date.isBefore(weekStart) && !date.isAfter(weekEnd);
    }).length;
  }

  /// Próximos entregables sin completar ordenados por fecha ascendente.
  List<Deliverable> get upcomingDeliverables {
    final pending = filteredDeliverables.where((d) => !d.isCompleted).toList()
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return pending;
  }

  /// Conteo de estado de entregables filtrados para la gráfica de estado.
  ({int completed, int pendingOnTime, int overdue})
      get deliverableStatusCounts {
    final today = AppDateUtils.dateOnly(DateTime.now());
    var completed = 0;
    var pendingOnTime = 0;
    var overdue = 0;

    for (final d in filteredDeliverables) {
      if (d.isCompleted) {
        completed++;
      } else if (d.dueDate.isBefore(today)) {
        overdue++;
      } else {
        pendingOnTime++;
      }
    }
    return (
      completed: completed,
      pendingOnTime: pendingOnTime,
      overdue: overdue,
    );
  }

  /// Resumen global normalizado (0..100%) de los cursos filtrados.
  ({
    double? averageNormalizedPercent,
    double averageCompletionPercent,
    int gradedCoursesCount,
  }) get overallAcademicSummary {
    final coursesToSummarize = filteredCourses;
    if (coursesToSummarize.isEmpty) {
      return (
        averageNormalizedPercent: null,
        averageCompletionPercent: 0.0,
        gradedCoursesCount: 0,
      );
    }

    var sumNormalized = 0.0;
    var gradedCourses = 0;
    var sumCompletion = 0.0;

    for (final course in coursesToSummarize) {
      final summary = evaluationForCourse(course);
      sumCompletion += summary.completedProgressPercent;
      if (summary.normalizedAveragePercent != null) {
        sumNormalized += summary.normalizedAveragePercent!;
        gradedCourses++;
      }
    }

    return (
      averageNormalizedPercent:
          gradedCourses > 0 ? sumNormalized / gradedCourses : null,
      averageCompletionPercent: sumCompletion / coursesToSummarize.length,
      gradedCoursesCount: gradedCourses,
    );
  }

  Future<void> loadAll() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final coreResults = await Future.wait([
        _service.fetchCourses(),
        _service.fetchDeliverables(),
      ]);
      _courses = coreResults[0] as List<Course>;
      _deliverables = coreResults[1] as List<Deliverable>;

      // Cargar nuevas tablas v2 de forma tolerante si el usuario aún no
      // ejecuta la migración SQL en Supabase.
      var schemaMissing = false;
      try {
        final v2Results = await Future.wait([
          _service.fetchInstitutions(),
          _service.fetchCourseRubrics(),
        ]);
        _institutions = v2Results[0] as List<Institution>;
        _rubrics = v2Results[1] as List<CourseRubric>;
      } on PostgrestException catch (_) {
        schemaMissing = true;
        _institutions = [];
        _rubrics = [];
      }
      _needsSchemaUpgrade = schemaMissing;

      // Validar que el filtro activo siga existiendo.
      if (_selectedInstitutionFilter != null &&
          _selectedInstitutionFilter != kNoInstitutionFilter &&
          institutionById(_selectedInstitutionFilter) == null) {
        _selectedInstitutionFilter = null;
      }
    } catch (e) {
      _errorMessage = 'No se pudieron cargar cursos y entregables: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // CRUD Instituciones
  // ---------------------------------------------------------------------------

  Future<bool> addInstitution({
    required String name,
    required String shortName,
    required String termLabel,
    required String colorHex,
    required double maxGrade,
    required double minPassingGrade,
  }) async {
    try {
      final created = await _service.createInstitution(
        name: name,
        shortName: shortName,
        termLabel: termLabel,
        colorHex: colorHex,
        maxGrade: maxGrade,
        minPassingGrade: minPassingGrade,
      );
      _institutions = [..._institutions, created];
      _needsSchemaUpgrade = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } on PostgrestException catch (e) {
      _errorMessage = 'Error al crear la institución: ${e.message}';
      notifyListeners();
      return false;
    } catch (e) {
      _errorMessage = 'Error al crear la institución: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateInstitution(Institution institution) async {
    try {
      final updated = await _service.updateInstitution(institution);
      _institutions = _institutions
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar la institución: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteInstitution(String institutionId) async {
    try {
      await _service.deleteInstitution(institutionId);
      _institutions =
          _institutions.where((i) => i.id != institutionId).toList();
      _courses = _courses
          .map(
            (c) => c.institutionId == institutionId
                ? c.copyWith(clearInstitutionId: true)
                : c,
          )
          .toList();
      if (_selectedInstitutionFilter == institutionId) {
        _selectedInstitutionFilter = null;
      }
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al eliminar la institución: $e';
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // CRUD Cursos
  // ---------------------------------------------------------------------------

  Future<bool> addCourse({
    required String name,
    required String colorHex,
    String? institutionId,
    double maxGrade = 100.0,
    double minPassingGrade = 70.0,
  }) async {
    try {
      final created = await _service.createCourse(
        name: name,
        colorHex: colorHex,
        institutionId: institutionId,
        maxGrade: maxGrade,
        minPassingGrade: minPassingGrade,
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
      _rubrics = _rubrics.where((r) => r.courseId != courseId).toList();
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

  // ---------------------------------------------------------------------------
  // CRUD Rubros de malla curricular
  // ---------------------------------------------------------------------------

  Future<bool> addRubric({
    required String courseId,
    required String name,
    required double weightPercent,
  }) async {
    try {
      final sortOrder = rubricsForCourse(courseId).length;
      final created = await _service.createCourseRubric(
        courseId: courseId,
        name: name,
        weightPercent: weightPercent,
        sortOrder: sortOrder,
      );
      _rubrics = [..._rubrics, created];
      _needsSchemaUpgrade = false;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al agregar el rubro: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateRubric(CourseRubric rubric) async {
    try {
      final updated = await _service.updateCourseRubric(rubric);
      _rubrics = _rubrics
          .map((item) => item.id == updated.id ? updated : item)
          .toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al actualizar el rubro: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteRubric(String rubricId) async {
    try {
      await _service.deleteCourseRubric(rubricId);
      _rubrics = _rubrics.where((r) => r.id != rubricId).toList();
      _deliverables = _deliverables
          .map(
            (d) => d.rubricId == rubricId
                ? d.copyWith(clearRubricId: true)
                : d,
          )
          .toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Error al eliminar el rubro: $e';
      notifyListeners();
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // CRUD Entregables
  // ---------------------------------------------------------------------------

  Future<bool> addDeliverable({
    required String courseId,
    String? rubricId,
    required String title,
    required String description,
    required DateTime dueDate,
    double? grade,
    bool isCompleted = false,
  }) async {
    try {
      final created = await _service.createDeliverable(
        courseId: courseId,
        rubricId: rubricId,
        title: title,
        description: description,
        dueDate: dueDate,
        grade: grade,
        isCompleted: isCompleted,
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

  Future<bool> updateDeliverableGrade(
    Deliverable deliverable,
    double? grade, {
    bool? markCompleted,
  }) async {
    final updatedLocal = deliverable.copyWith(
      grade: grade,
      clearGrade: grade == null,
      isCompleted: markCompleted ?? (grade != null ? true : deliverable.isCompleted),
    );
    return updateDeliverable(updatedLocal);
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
    _institutions = [];
    _courses = [];
    _rubrics = [];
    _deliverables = [];
    _selectedInstitutionFilter = null;
    _needsSchemaUpgrade = false;
    _errorMessage = null;
    _isLoading = false;
    notifyListeners();
  }
}
