import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/ride.dart';
import '../models/track_point.dart';
import '../services/ride_repository.dart';
import '../services/settings_controller.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../utils/geo.dart';
import '../utils/gpx.dart';
import '../utils/map_styles.dart';
import '../widgets/panel.dart';
import '../widgets/ride_map.dart';
import '../widgets/speed_chart.dart';
import '../widgets/stat_tile.dart';

class _Split {
  const _Split({required this.index, required this.seconds, required this.speed});

  final int index;
  final int seconds;
  final double speed;
}

class RideDetailScreen extends StatelessWidget {
  const RideDetailScreen({super.key, required this.ride});

  final Ride ride;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final useMiles = settings.useMiles;
    final scheme = Theme.of(context).colorScheme;
    final style = mapStyleAt(settings.mapStyleIndex);
    final splits = _buildSplits(ride.points, useMiles ? metersPerMile : 1000.0);

    return Scaffold(
      appBar: AppBar(
        title: Text(ride.name),
        actions: <Widget>[
          IconButton(
            tooltip: 'Ekspor GPX',
            onPressed: () => _exportGpx(context),
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            tooltip: 'Hapus perjalanan',
            onPressed: () => _confirmDelete(context),
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: <Widget>[
          Text(
            '${formatDateLong(ride.startedAt)} • ${formatClock(ride.startedAt)}',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                distanceValue(ride.distanceMeters, useMiles: useMiles, decimals: 2),
                style: const TextStyle(
                  fontSize: 46,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.6,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                distanceUnit(useMiles: useMiles),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${formatDuration(ride.activeDuration)} bergerak • ${ride.points.length} titik GPS',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: SizedBox(
              height: 240,
              child: RideMap(
                points: ride.points,
                styleIndex: settings.mapStyleIndex,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Peta: ${effectiveStyleName(style)} • ${effectiveAttribution(style)}',
            style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _exportGpx(context),
              icon: const Icon(Icons.file_download_outlined),
              label: const Text('Ekspor GPX'),
            ),
          ),
          const SizedBox(height: 20),
          const SectionLabel('Statistik'),
          StatPair(
            StatTile(
              label: 'Kecepatan rata-rata',
              value: speedValue(ride.averageSpeedMps, useMiles: useMiles),
              unit: useMiles ? 'mph' : 'km/j',
            ),
            StatTile(
              label: 'Kecepatan maks',
              value: speedValue(ride.maxSpeedMps, useMiles: useMiles),
              unit: useMiles ? 'mph' : 'km/j',
            ),
          ),
          const SizedBox(height: 12),
          StatPair(
            StatTile(
              label: 'Elevasi',
              value: ride.elevationGainMeters.round().toString(),
              unit: 'm',
            ),
            StatTile(
              label: 'Kalori',
              value: '${ride.calories}',
              unit: 'kkal',
            ),
          ),
          const SizedBox(height: 12),
          StatPair(
            StatTile(
              label: 'Durasi total',
              value: formatDuration(ride.elapsed),
            ),
            StatTile(
              label: 'Waktu bergerak',
              value: formatDuration(ride.activeDuration),
            ),
          ),
          const SizedBox(height: 24),
          const SectionLabel('Profil kecepatan'),
          Panel(child: SpeedChart(points: ride.points, useMiles: useMiles)),
          const SizedBox(height: 24),
          SectionLabel(useMiles ? 'Split per mil' : 'Split per kilometer'),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: splits.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'Perjalanan terlalu pendek untuk split.',
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : Column(
                    children: <Widget>[
                      for (final split in splits) _SplitRow(
                        split: split,
                        useMiles: useMiles,
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  List<_Split> _buildSplits(List<TrackPoint> points, double segmentMeters) {
    final splits = <_Split>[];
    var accumulated = 0.0;
    var segmentStart = points.isNotEmpty ? points.first.time : DateTime.now();
    var index = 1;

    for (var i = 1; i < points.length; i++) {
      accumulated += haversineMeters(
        points[i - 1].latitude,
        points[i - 1].longitude,
        points[i].latitude,
        points[i].longitude,
      );
      if (accumulated < segmentMeters) continue;
      final seconds = points[i].time.difference(segmentStart).inSeconds;
      splits.add(
        _Split(
          index: index,
          seconds: seconds,
          speed: seconds > 0 ? segmentMeters / seconds : 0,
        ),
      );
      index += 1;
      accumulated = 0;
      segmentStart = points[i].time;
    }
    return splits;
  }

  Future<void> _exportGpx(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final box = context.findRenderObject() as RenderBox?;
    try {
      final dir = await getTemporaryDirectory();
      final name = gpxFileName(ride);
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      await file.writeAsString(buildGpx(ride), flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: <XFile>[
            XFile(
              file.path,
              mimeType: 'application/gpx+xml',
              name: name,
            ),
          ],
          subject: ride.name,
          title: 'Ekspor GPX',
          sharePositionOrigin:
              box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal ekspor GPX: $error')),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final repository = context.read<RideRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus perjalanan?'),
        content: const Text('Data perjalanan ini akan dihapus permanen.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await repository.remove(ride.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}

class _SplitRow extends StatelessWidget {
  const _SplitRow({required this.split, required this.useMiles});

  final _Split split;
  final bool useMiles;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final divider = Divider(
      height: 1,
      color: scheme.outlineVariant.withValues(alpha: 0.4),
    );
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: <Widget>[
              SizedBox(
                width: 34,
                child: Text(
                  '${split.index}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  useMiles ? 'Mil ${split.index}' : 'Km ${split.index}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                formatDuration(Duration(seconds: split.seconds)),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 14),
              SizedBox(
                width: 58,
                child: Text(
                  '${speedValue(split.speed, useMiles: useMiles)} ${useMiles ? 'mph' : 'km/j'}',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ),
        divider,
      ],
    );
  }
}
