import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ride.dart';
import '../services/ride_repository.dart';
import '../services/settings_controller.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/panel.dart';
import '../widgets/stat_tile.dart';

class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<RideRepository>();
    final settings = context.watch<SettingsController>();
    final useMiles = settings.useMiles;
    final now = DateTime.now();
    final weeks = repository.weeklyDistances(now, 8);
    final weekLabels = List<String>.generate(
      8,
      (index) => formatDateCompact(repository.weekStartFor(now, 7 - index)),
    );

    final longest = repository.longestRide;
    final fastest = repository.fastestRide;
    final biggestClimb = repository.biggestClimb;
    final longestDuration = repository.longestDurationRide;
    final topSpeed = repository.bestMaxSpeedRide;

    return Scaffold(
      appBar: AppBar(title: const Text('Rekor pribadi')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
        children: <Widget>[
          Text(
            'Pencapaian terbaikmu dari semua perjalanan yang tersimpan.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          if (repository.isEmpty)
            Panel(
              child: Column(
                children: <Widget>[
                  const Icon(Icons.emoji_events_outlined, size: 36),
                  const SizedBox(height: 10),
                  const Text(
                    'Rekor belum tersedia',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Selesaikan minimal satu perjalanan untuk melihat rekor.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          else ...<Widget>[
            _RecordTile(
              icon: Icons.straighten_rounded,
              title: 'Jarak terjauh',
              value: formatDistance(longest!.distanceMeters, useMiles: useMiles),
              subtitle: _rideSubtitle(longest),
            ),
            const SizedBox(height: 10),
            _RecordTile(
              icon: Icons.speed_rounded,
              title: 'Rata-rata tercepat',
              value: formatSpeed(fastest!.averageSpeedMps, useMiles: useMiles),
              subtitle: _rideSubtitle(fastest),
            ),
            const SizedBox(height: 10),
            _RecordTile(
              icon: Icons.terrain_rounded,
              title: 'Tanjakan terbesar',
              value: formatElevation(biggestClimb!.elevationGainMeters),
              subtitle: _rideSubtitle(biggestClimb),
            ),
            const SizedBox(height: 10),
            _RecordTile(
              icon: Icons.timer_outlined,
              title: 'Durasi terlama',
              value: formatDurationWords(longestDuration!.activeDuration),
              subtitle: _rideSubtitle(longestDuration),
            ),
            const SizedBox(height: 10),
            _RecordTile(
              icon: Icons.bolt_rounded,
              title: 'Kecepatan puncak',
              value: formatSpeed(topSpeed!.maxSpeedMps, useMiles: useMiles),
              subtitle: _rideSubtitle(topSpeed),
            ),
          ],
          const SizedBox(height: 26),
          const SectionLabel('Volume 8 minggu terakhir'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(
                      distanceValue(
                        weeks.fold(0.0, (sum, value) => sum + value),
                        useMiles: useMiles,
                        decimals: 0,
                      ),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '${distanceUnit(useMiles: useMiles)} dalam 8 minggu',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 170,
                  child: _WeeklyBarChart(
                    values: weeks,
                    labels: weekLabels,
                    useMiles: useMiles,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionLabel('Total sepanjang waktu'),
          StatPair(
            StatTile(
              label: 'Total jarak',
              value: distanceValue(repository.totalDistanceMeters,
                  useMiles: useMiles, decimals: 0),
              unit: distanceUnit(useMiles: useMiles),
            ),
            StatTile(label: 'Total gowes', value: '${repository.totalRides}'),
          ),
          const SizedBox(height: 12),
          StatPair(
            StatTile(
              label: 'Total elevasi',
              value: repository.totalElevationMeters.round().toString(),
              unit: 'm',
            ),
            StatTile(
              label: 'Total waktu',
              value: formatDurationWords(repository.totalDuration),
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            child: Row(
              children: <Widget>[
                Icon(Icons.local_fire_department_rounded,
                    color: accentColor(context)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${repository.totalCalories.round()} kkal terbakar dari seluruh perjalanan.',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _rideSubtitle(Ride ride) =>
      '${ride.name} • ${formatDateShort(ride.startedAt)}';
}

class _RecordTile extends StatelessWidget {
  const _RecordTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = accentColor(context);
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({
    required this.values,
    required this.labels,
    required this.useMiles,
  });

  final List<double> values;
  final List<String> labels;
  final bool useMiles;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = accentColor(context);
    final inUnits = values
        .map((meters) => useMiles ? meters / metersPerMile : meters / 1000)
        .toList(growable: false);
    final maxValue = inUnits.fold<double>(0, math.max);
    final maxY = math.max(5.0, (maxValue * 1.25 / 5).ceil() * 5.0);
    final interval = maxY <= 10 ? 5.0 : (maxY / 4).ceilToDouble();

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                BarTooltipItem(
              '${rod.toY.toStringAsFixed(1)} ${useMiles ? 'mi' : 'km'}',
              const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: interval,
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
              reservedSize: 30,
              interval: interval,
              getTitlesWidget: (value, meta) => Text(
                value.toInt().toString(),
                style: TextStyle(fontSize: 9, color: scheme.onSurfaceVariant),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 26,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= labels.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    labels[index],
                    style: TextStyle(
                      fontSize: 8.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List<BarChartGroupData>.generate(
          inUnits.length,
          (index) => BarChartGroupData(
            x: index,
            barRods: <BarChartRodData>[
              BarChartRodData(
                toY: inUnits[index],
                width: 16,
                color: index == inUnits.length - 1
                    ? accent
                    : accent.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
