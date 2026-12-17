import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ride.dart';
import '../services/ride_repository.dart';
import '../services/settings_controller.dart';
import '../utils/formatters.dart';
import '../widgets/panel.dart';
import '../widgets/ride_card.dart';
import '../widgets/stat_tile.dart';
import 'ride_detail_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = context.watch<RideRepository>();
    final settings = context.watch<SettingsController>();
    final rides = repository.rides;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat gowes'),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                '${rides.length} perjalanan',
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
      body: rides.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(Icons.route_rounded, size: 48, color: scheme.onSurfaceVariant),
                    const SizedBox(height: 14),
                    const Text(
                      'Belum ada riwayat',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Semua perjalanan yang kamu simpan akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
              children: <Widget>[
                StatPair(
                  StatTile(
                    label: 'Total jarak',
                    value: distanceValue(repository.totalDistanceMeters,
                        useMiles: settings.useMiles, decimals: 0),
                    unit: distanceUnit(useMiles: settings.useMiles),
                  ),
                  StatTile(
                    label: 'Total waktu',
                    value: formatDurationWords(repository.totalDuration),
                  ),
                ),
                const SizedBox(height: 20),
                ...List<Widget>.generate(rides.length, (index) {
                  final ride = rides[index];
                  final showMonthHeader = index == 0 ||
                      rides[index - 1].startedAt.month != ride.startedAt.month ||
                      rides[index - 1].startedAt.year != ride.startedAt.year;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      if (showMonthHeader)
                        Padding(
                          padding: EdgeInsets.only(
                            top: index == 0 ? 0 : 18,
                            bottom: 10,
                          ),
                          child: SectionLabel(
                            '${_monthName(ride.startedAt.month)} ${ride.startedAt.year}',
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: RideCard(
                          ride: ride,
                          onTap: () => _openDetail(context, ride),
                          onLongPress: () => _confirmDelete(context, ride),
                        ),
                      ),
                    ],
                  );
                }),
              ],
            ),
    );
  }

  static const List<String> _months = <String>[
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static String _monthName(int month) => _months[(month - 1) % 12];

  void _openDetail(BuildContext context, Ride ride) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RideDetailScreen(ride: ride)),
    );
  }

  Future<void> _confirmDelete(BuildContext context, Ride ride) async {
    final repository = context.read<RideRepository>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus perjalanan?'),
        content: Text('"${ride.name}" akan dihapus permanen dari perangkat ini.'),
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
    }
  }
}
