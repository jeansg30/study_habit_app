import 'dart:math' as math;

import 'package:study_habit_app/models/course.dart';
import 'package:study_habit_app/models/course_rubric.dart';
import 'package:study_habit_app/models/deliverable.dart';

/// Detalle calculado de un rubro dentro de la malla de un curso.
class RubricEvaluationDetail {
  const RubricEvaluationDetail({
    required this.rubric,
    required this.deliverables,
    required this.itemSharePercent,
    required this.completedWeightPercent,
    required this.evaluatedWeightPercent,
    required this.earnedGradePoints,
    required this.maxGradePoints,
  });

  final CourseRubric rubric;
  final List<Deliverable> deliverables;
  final double itemSharePercent;
  final double completedWeightPercent;
  final double evaluatedWeightPercent;
  final double earnedGradePoints;
  final double maxGradePoints;

  int get completedCount => deliverables.where((d) => d.isCompleted).length;
  int get gradedCount => deliverables.where((d) => d.grade != null).length;
}

/// Resumen académico calculado para un curso según su malla y calificaciones.
class CourseEvaluationSummary {
  const CourseEvaluationSummary({
    required this.course,
    required this.rubricDetails,
    required this.unassignedDeliverables,
    required this.configuredWeightPercent,
    required this.accumulatedGrade,
    required this.evaluatedWeightPercent,
    required this.currentAverageOnEvaluated,
    required this.normalizedAveragePercent,
    required this.completedProgressPercent,
    required this.remainingWeightPercent,
    required this.alreadyPassed,
    required this.neededAverageToPass,
    required this.isAtRisk,
    required this.totalDeliverables,
    required this.completedDeliverables,
    required this.gradedDeliverables,
  });

  final Course course;
  final List<RubricEvaluationDetail> rubricDetails;
  final List<Deliverable> unassignedDeliverables;
  final double configuredWeightPercent;
  final double accumulatedGrade;
  final double evaluatedWeightPercent;
  final double? currentAverageOnEvaluated;
  final double? normalizedAveragePercent;
  final double completedProgressPercent;
  final double remainingWeightPercent;
  final bool alreadyPassed;
  final double? neededAverageToPass;
  final bool isAtRisk;
  final int totalDeliverables;
  final int completedDeliverables;
  final int gradedDeliverables;

  /// Formatea valores numéricos omitiendo `.0` innecesarios (`85`, `16.5`).
  static String formatScore(double value) {
    final rounded = (value * 10).round() / 10;
    if ((rounded - rounded.roundToDouble()).abs() < 0.001) {
      return rounded.round().toString();
    }
    return rounded.toStringAsFixed(1);
  }

  /// Devuelve el peso porcentual individual correspondiente a un entregable.
  double? sharePercentForDeliverable(Deliverable deliverable) {
    if (deliverable.rubricId != null) {
      for (final detail in rubricDetails) {
        if (detail.rubric.id == deliverable.rubricId) {
          return detail.itemSharePercent;
        }
      }
    }
    if (rubricDetails.isEmpty && unassignedDeliverables.isNotEmpty) {
      return 100.0 / unassignedDeliverables.length;
    }
    return null;
  }

  factory CourseEvaluationSummary.compute({
    required Course course,
    required List<CourseRubric> rubrics,
    required List<Deliverable> deliverables,
  }) {
    final validRubricIds = rubrics.map((r) => r.id).toSet();
    final sortedRubrics = [...rubrics]
      ..sort((a, b) {
        final byOrder = a.sortOrder.compareTo(b.sortOrder);
        if (byOrder != 0) return byOrder;
        return a.createdAt.compareTo(b.createdAt);
      });

    final totalCount = deliverables.length;
    final completedCount = deliverables.where((d) => d.isCompleted).length;
    final gradedCount = deliverables.where((d) => d.grade != null).length;

    final unassigned = deliverables
        .where((d) => d.rubricId == null || !validRubricIds.contains(d.rubricId))
        .toList();

    final configuredWeight = sortedRubrics.fold<double>(
      0.0,
      (sum, r) => sum + r.weightPercent,
    );

    final details = <RubricEvaluationDetail>[];
    var totalCompletedWeight = 0.0;
    var totalEvaluatedWeight = 0.0;
    var totalEarnedPoints = 0.0;
    var anyRubricHasDeliverables = false;

    for (final rubric in sortedRubrics) {
      final items =
          deliverables.where((d) => d.rubricId == rubric.id).toList();
      if (items.isNotEmpty) anyRubricHasDeliverables = true;

      final share = items.isEmpty
          ? rubric.weightPercent
          : rubric.weightPercent / items.length;
      final completedWeight =
          items.where((d) => d.isCompleted).length * share;
      final evaluatedWeight =
          items.where((d) => d.grade != null).length * share;

      var earned = 0.0;
      for (final item in items) {
        final g = item.grade;
        if (g != null) {
          earned += g * (share / 100.0);
        }
      }

      totalCompletedWeight += completedWeight;
      totalEvaluatedWeight += evaluatedWeight;
      totalEarnedPoints += earned;

      details.add(
        RubricEvaluationDetail(
          rubric: rubric,
          deliverables: items,
          itemSharePercent: share,
          completedWeightPercent: completedWeight,
          evaluatedWeightPercent: evaluatedWeight,
          earnedGradePoints: earned,
          maxGradePoints: course.maxGrade * (rubric.weightPercent / 100.0),
        ),
      );
    }

    // Fallback cuando aún no hay rubros configurados: repartir 100% equitativamente.
    if (sortedRubrics.isEmpty && deliverables.isNotEmpty) {
      final equalShare = 100.0 / deliverables.length;
      totalCompletedWeight = completedCount * equalShare;
      totalEvaluatedWeight = gradedCount * equalShare;
      for (final d in deliverables) {
        if (d.grade != null) {
          totalEarnedPoints += d.grade! * (equalShare / 100.0);
        }
      }
    }

    final clampedAccumulated =
        totalEarnedPoints.clamp(0.0, course.maxGrade).toDouble();

    final currentAvg = totalEvaluatedWeight > 0
        ? (clampedAccumulated / (totalEvaluatedWeight / 100.0))
            .clamp(0.0, course.maxGrade)
            .toDouble()
        : null;

    final normalizedAvgPct = currentAvg != null && course.maxGrade > 0
        ? (currentAvg / course.maxGrade) * 100.0
        : null;

    final double completedProgressPct;
    if (totalCount == 0) {
      completedProgressPct = 0.0;
    } else if (anyRubricHasDeliverables && configuredWeight > 0) {
      final base = math.max(100.0, configuredWeight);
      completedProgressPct =
          ((totalCompletedWeight / base) * 100.0).clamp(0.0, 100.0).toDouble();
    } else {
      completedProgressPct =
          ((completedCount / totalCount) * 100.0).clamp(0.0, 100.0).toDouble();
    }

    final targetTotalWeight = math.max(100.0, configuredWeight);
    final remainingWeight =
        math.max(0.0, targetTotalWeight - totalEvaluatedWeight);

    final alreadyPassed =
        clampedAccumulated + 1e-6 >= course.minPassingGrade;

    double? neededAvg;
    if (alreadyPassed) {
      neededAvg = 0.0;
    } else if (remainingWeight > 0.01) {
      neededAvg =
          (course.minPassingGrade - clampedAccumulated) / (remainingWeight / 100.0);
    } else {
      neededAvg = null;
    }

    final isAtRisk = !alreadyPassed &&
        (neededAvg == null || neededAvg > course.maxGrade + 1e-6);

    return CourseEvaluationSummary(
      course: course,
      rubricDetails: details,
      unassignedDeliverables: unassigned,
      configuredWeightPercent: configuredWeight,
      accumulatedGrade: clampedAccumulated,
      evaluatedWeightPercent: totalEvaluatedWeight,
      currentAverageOnEvaluated: currentAvg,
      normalizedAveragePercent: normalizedAvgPct,
      completedProgressPercent: completedProgressPct,
      remainingWeightPercent: remainingWeight,
      alreadyPassed: alreadyPassed,
      neededAverageToPass: neededAvg,
      isAtRisk: isAtRisk,
      totalDeliverables: totalCount,
      completedDeliverables: completedCount,
      gradedDeliverables: gradedCount,
    );
  }
}
