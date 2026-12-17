import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ride.dart';
import '../services/ride_repository.dart';
import '../services/settings_controller.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/panel.dart';
import '../widgets/ride_map.dart';
import '../widgets/speed_chart.dart';
import '../widgets/stat_tile.dart';

class RideSummaryScreen extends StatefulWidget {
  const RideSummaryScreen({super.key, required this.ride});

  final Ride ride;

  @override
  State<RideSummaryScreen> createState() => _RideSummaryScreenState();
}

class _RideSummaryScreenState extends State<RideSummaryScreen> {
  late final TextEditingController _nameController =
      TextEditingController(text: widget.ride.name);
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final useMiles = settings.useMiles;
    final ride = widget.ride;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ringkasan gowes'),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Buang'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: <Widget>[
          Panel(
            color: accentColor(context),
            borderColor: Colors.transparent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'PERJALANAN SELESAI',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(
                      distanceValue(
                        ride.distanceMeters,
                        useMiles: useMiles,
                        decimals: 2,
                      ),
                      style: const TextStyle(
                        fontSize: 52,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -2,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      distanceUnit(useMiles: useMiles),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatDuration(ride.activeDuration)} bergerak • ${formatClock(ride.startedAt)} – ${formatClock(ride.endedAt)}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Nama perjalanan',
              prefixIcon: Icon(Icons.edit_outlined),
            ),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radius),
            child: SizedBox(
              height: 200,
              child: RideMap(
                points: ride.points,
                styleIndex: settings.mapStyleIndex,
              ),
            ),
          ),
          const SizedBox(height: 18),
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
          const SizedBox(height: 20),
          const SectionLabel('Profil kecepatan'),
          Panel(child: SpeedChart(points: ride.points, useMiles: useMiles)),
          const SizedBox(height: 22),
          SizedBox(
            height: 58,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(_saving ? 'MENYIMPAN…' : 'SIMPAN PERJALANAN'),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Data disimpan lokal di perangkat ini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final name = _nameController.text.trim();
    final repository = context.read<RideRepository>();
    await repository.add(
      name.isEmpty ? widget.ride : widget.ride.withName(name),
    );
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    messenger.showSnackBar(
      const SnackBar(content: Text('Perjalanan tersimpan di riwayat.')),
    );
  }
}
