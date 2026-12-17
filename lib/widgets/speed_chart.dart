import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/track_point.dart';
import '../theme.dart';

/// Grafik kecepatan terhadap waktu tempuh.
class SpeedChart extends StatelessWidget {
  const SpeedChart({
    super.key,
    required this.points,
    required this.useMiles,
  });

  final List<TrackPoint> points;
  final bool useMiles;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (points.length < 3) {
      return SizedBox(
        height: 160,
        child: Center(
          child: Text(
            'Grafik kecepatan muncul setelah beberapa titik rekaman.',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12),
          ),
        ),
      );
    }

    final start = points.first.time;
    final step = math.max(1, (points.length / 200).ceil());
    final spots = <FlSpot>[];
    var maxSpeed = 0.0;
    for (var i = 0; i < points.length; i += step) {
      final point = points[i];
      final minutes = point.time.difference(start).inSeconds / 60.0;
      final speed = useMiles ? point.speed * 2.236936 : point.speed * 3.6;
      maxSpeed = math.max(maxSpeed, speed);
      spots.add(FlSpot(minutes, speed));
    }
    if (spots.length < 2) {
      return const SizedBox(height: 160);
    }

    final totalMinutes = points.last.time.difference(start).inSeconds / 60.0;
    final maxY = math.max(10.0, (maxSpeed * 1.25 / 5).ceil() * 5.0);
    final leftInterval = maxY <= 15 ? 5.0 : (maxY / 4).ceilToDouble();
    final bottomInterval = math.max(1.0, (totalMinutes / 4).ceilToDouble());
    final accent = Theme.of(context).brightness == Brightness.dark
        ? AppColors.lime
        : scheme.primary;

    return SizedBox(
      height: 190,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: math.max(totalMinutes, 1),
          minY: 0,
          maxY: maxY,
          lineTouchData: const LineTouchData(enabled: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: leftInterval,
            getDrawingHorizontalLine: (value) => FlLine(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 34,
                interval: leftInterval,
                getTitlesWidget: (value, meta) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    value.toInt().toString(),
                    style: TextStyle(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: bottomInterval,
                getTitlesWidget: (value, meta) => Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '${value.round()}m',
                    style: TextStyle(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
          lineBarsData: <LineChartBarData>[
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.2,
              preventCurveOverShooting: true,
              barWidth: 3,
              color: accent,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: accent.withValues(alpha: 0.16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
