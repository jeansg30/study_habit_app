import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

/// Gráfica de anillo con el estado de entregables:
/// Completados, Pendientes a tiempo y Atrasados.
class DeliverablesStatusChart extends StatelessWidget {
  const DeliverablesStatusChart({
    super.key,
    required this.completed,
    required this.pendingOnTime,
    required this.overdue,
  });

  final int completed;
  final int pendingOnTime;
  final int overdue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = completed + pendingOnTime + overdue;

    final segments = <({String label, int count, Color color})>[
      (
        label: 'Completados',
        count: completed,
        color: const Color(0xFF10B981),
      ),
      (
        label: 'A tiempo',
        count: pendingOnTime,
        color: theme.colorScheme.primary,
      ),
      (
        label: 'Atrasados',
        count: overdue,
        color: theme.colorScheme.error,
      ),
    ];

    final activeSections = segments.where((s) => s.count > 0).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Estado de entregables',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Completados, en plazo y atrasados',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            if (total == 0)
              SizedBox(
                height: 170,
                child: Center(
                  child: Text(
                    'Aún no hay entregables para analizar.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              Row(
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            centerSpaceRadius: 42,
                            sectionsSpace: 2.5,
                            sections: activeSections.map((s) {
                              return PieChartSectionData(
                                value: s.count.toDouble(),
                                color: s.color,
                                radius: 22,
                                showTitle: false,
                              );
                            }).toList(),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$total',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              total == 1 ? 'total' : 'totales',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: segments.map((s) {
                        final pct =
                            total == 0 ? 0 : ((s.count / total) * 100).round();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: s.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.label,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: s.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${s.count} ($pct%)',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: s.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
