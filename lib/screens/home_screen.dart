import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/ride.dart';
import '../services/ride_repository.dart';
import '../services/settings_controller.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/panel.dart';
import '../widgets/ride_card.dart';
import '../widgets/stat_tile.dart';
import 'ride_detail_screen.dart';
import 'ride_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onSeeHistory});

  final VoidCallback onSeeHistory;

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final repository = context.watch<RideRepository>();
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();

    final weekMeters = repository.distanceThisWeek(now);
    final goalMeters = settings.weeklyGoalKm * 1000.0;
    final progress = goalMeters <= 0 ? 0.0 : (weekMeters / goalMeters).clamp(0.0, 1.0);
    final recent = repository.rides.take(3).toList();

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        _greeting(now),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Waktunya gowes.',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ],
                  ),
                ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 46,
                    height: 46,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            _StartCard(
              onStart: () => _openRide(context, settings),
            ),
            const SizedBox(height: 20),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Expanded(
                        child: Text(
                          'Target mingguan',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${(progress * 100).round()}%',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: accentColor(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: <Widget>[
                      Text(
                        distanceValue(weekMeters, useMiles: settings.useMiles),
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '/ ${settings.weeklyGoalKm} km • ${repository.ridesThisWeek(now)} gowes',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: scheme.surfaceContainer,
                      valueColor: AlwaysStoppedAnimation<Color>(accentColor(context)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const SectionLabel('Statistik sepanjang waktu'),
            StatPair(
              StatTile(
                label: 'Total jarak',
                value: distanceValue(repository.totalDistanceMeters,
                    useMiles: settings.useMiles, decimals: 0),
                unit: distanceUnit(useMiles: settings.useMiles),
                icon: Icons.straighten_rounded,
              ),
              StatTile(
                label: 'Perjalanan',
                value: '${repository.totalRides}',
                unit: 'gowes',
                icon: Icons.repeat_rounded,
              ),
            ),
            const SizedBox(height: 12),
            StatPair(
              StatTile(
                label: 'Total elevasi',
                value: repository.totalElevationMeters.round().toString(),
                unit: 'm',
                icon: Icons.terrain_rounded,
              ),
              StatTile(
                label: 'Waktu gowes',
                value: formatDurationWords(repository.totalDuration),
                icon: Icons.timer_outlined,
              ),
            ),
            const SizedBox(height: 24),
            SectionLabel(
              'Perjalanan terakhir',
              trailing: TextButton(
                onPressed: onSeeHistory,
                child: const Text('Lihat semua'),
              ),
            ),
            if (recent.isEmpty)
              Panel(
                child: Column(
                  children: <Widget>[
                    Icon(
                      Icons.map_outlined,
                      size: 34,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Belum ada perjalanan',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tekan "Mulai perjalanan" untuk merekam gowes pertamamu.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              ...recent.map(
                (ride) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: RideCard(
                    ride: ride,
                    onTap: () => _openDetail(context, ride),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            _TipCard(useMiles: settings.useMiles),
          ],
        ),
      ),
    );
  }

  static String _greeting(DateTime now) {
    if (now.hour < 11) return 'SELAMAT PAGI';
    if (now.hour < 15) return 'SELAMAT SIANG';
    if (now.hour < 19) return 'SELAMAT SORE';
    return 'SELAMAT MALAM';
  }

  void _openRide(BuildContext context, SettingsController settings) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RideScreen(simulate: settings.simulate),
      ),
    );
  }

  void _openDetail(BuildContext context, Ride ride) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RideDetailScreen(ride: ride),
      ),
    );
  }
}

class _StartCard extends StatelessWidget {
  const _StartCard({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Color(0xFFD7FA5C), Color(0xFF9ADB16)],
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.lime.withValues(alpha: 0.22),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.ink.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'GPS • PETA OPEN SOURCE',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                    color: AppColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text(
            'Mulai\nperjalanan',
            style: TextStyle(
              fontSize: 34,
              height: 0.98,
              fontWeight: FontWeight.w900,
              letterSpacing: -1.2,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Rekam rute, kecepatan, dan elevasi secara real-time.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: AppColors.ink.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onStart,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 17),
              ),
              icon: const Icon(Icons.play_arrow_rounded, size: 22),
              label: const Text('GOWES SEKARANG'),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.useMiles});

  final bool useMiles;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Panel(
      color: scheme.surfaceContainer.withValues(alpha: 0.6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.lightbulb_outline_rounded, size: 20, color: accentColor(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Tips: aktifkan mode simulasi di Setelan jika ingin mencoba '
              'pencatatan tanpa keluar rumah. Semua data tersimpan lokal di perangkat.',
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
