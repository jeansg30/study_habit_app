import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import 'package:study_habit_app/config/date_utils.dart';

/// Gráfica de línea con área degradada mostrando minutos diarios de Pomodoro.
class PomodoroTrendChart extends StatefulWidget {
  const PomodoroTrendChart({
    super.key,
    required this.dailySeriesBuilder,
  });

  final List<({DateTime date, int minutes})> Function(int days)
      dailySeriesBuilder;

  @override
  State<PomodoroTrendChart> createState() => _PomodoroTrendChartState();
}

class _PomodoroTrendChartState extends State<PomodoroTrendChart> {
  int _selectedDays = 7;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final series = widget.dailySeriesBuilder(_selectedDays);
    final totalMinutes =
        series.fold<int>(0, (sum, entry) => sum + entry.minutes);
    final maxMinutes = series.fold<int>(
      0,
      (best, entry) => math.max(best, entry.minutes),
    );
    final chartMaxY = math.max(30.0, (maxMinutes * 1.25).ceilToDouble());
    final interval = (chartMaxY / 3).ceilToDouble();

    final accent = theme.colorScheme.primary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tendencia de enfoque',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$totalMinutes min acumulados en $_selectedDays días',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                SegmentedButton<int>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(value: 7, label: Text('7 d')),
                    ButtonSegment(value: 14, label: Text('14 d')),
                  ],
                  selected: {_selectedDays},
                  onSelectionChanged: (sel) {
                    setState(() => _selectedDays = sel.first);
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (totalMinutes == 0)
              SizedBox(
                height: 190,
                child: Center(
                  child: Text(
                    'Completa una sesión de Pomodoro para ver tu curva de enfoque.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              SizedBox(
                height: 190,
                child: LineChart(
                  LineChartData(
                    minY: 0,
                    maxY: chartMaxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: interval,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.35),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipItems: (spots) {
                          return spots.map((spot) {
                            final idx = spot.x.toInt();
                            final item = series[idx];
                            return LineTooltipItem(
                              '${AppDateUtils.formatShortDate(item.date)}\n${item.minutes} min',
                              TextStyle(
                                color: theme.colorScheme.onInverseSurface,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 38,
                          interval: interval,
                          getTitlesWidget: (value, _) {
                            return Text(
                              '${value.toInt()}m',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          interval: _selectedDays == 14 ? 2 : 1,
                          getTitlesWidget: (value, _) {
                            final idx = value.toInt();
                            if (idx < 0 || idx >= series.length) {
                              return const SizedBox.shrink();
                            }
                            final date = series[idx].date;
                            final label = _selectedDays == 7
                                ? AppDateUtils.formatWeekdayShort(date)
                                : '${date.day}';
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                label,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        isCurved: true,
                        preventCurveOverShooting: true,
                        color: accent,
                        barWidth: 3,
                        dotData: FlDotData(
                          show: true,
                          getDotPainter: (spot, percent, bar, index) {
                            return FlDotCirclePainter(
                              radius: spot.y > 0 ? 3.5 : 1.5,
                              color: accent,
                              strokeWidth: 1.5,
                              strokeColor: theme.colorScheme.surface,
                            );
                          },
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              accent.withValues(alpha: 0.28),
                              accent.withValues(alpha: 0.02),
                            ],
                          ),
                        ),
                        spots: List.generate(series.length, (i) {
                          return FlSpot(
                            i.toDouble(),
                            series[i].minutes.toDouble(),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
