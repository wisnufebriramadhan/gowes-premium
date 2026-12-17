import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:provider/provider.dart';

import '../models/ride.dart';
import '../services/ride_media_handler.dart';
import '../services/ride_repository.dart';
import '../services/ride_tracker.dart';
import '../services/settings_controller.dart';
import '../theme.dart';
import '../utils/formatters.dart';
import '../widgets/cycling_animation.dart';
import '../widgets/panel.dart';
import '../widgets/ride_map.dart';
import 'ride_summary_screen.dart';

class RideScreen extends StatefulWidget {
  const RideScreen({super.key, required this.simulate});

  final bool simulate;

  @override
  State<RideScreen> createState() => _RideScreenState();
}

class _RideScreenState extends State<RideScreen> {
  late final RideTracker _tracker = RideTracker(simulate: widget.simulate);
  final MapController _mapController = MapController();
  late final RideMediaHandler _mediaHandler;
  bool _follow = true;
  RideStatus? _notifiedStatus;
  int _notifiedSecond = -1;

  @override
  void initState() {
    super.initState();
    _mediaHandler = context.read<RideMediaHandler>();
    _mediaHandler.onPlay = _handleMediaPlay;
    _mediaHandler.onPause = _handleMediaPause;
    _mediaHandler.onStop = _handleMediaStop;
    _tracker.addListener(_handleTrackerChange);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _requestNotificationPermission();
      if (mounted) _tracker.prepare();
    });
  }

  static const MethodChannel _notificationChannel =
      MethodChannel('id.gowes.gowes_premium/notifications');

  Future<void> _requestNotificationPermission() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _notificationChannel.invokeMethod<void>('requestPermission');
    } catch (_) {
      // Izin notifikasi opsional; rekaman tetap berjalan tanpanya.
    }
  }

  void _handleMediaPlay() {
    if (_tracker.status == RideStatus.paused) {
      _tracker.resume();
      if (mounted) setState(() => _follow = true);
    }
  }

  void _handleMediaPause() {
    if (_tracker.status == RideStatus.recording) {
      _tracker.pause();
    }
  }

  void _handleMediaStop() {
    _finishFromNotification();
  }

  Future<void> _finishFromNotification() async {
    if (!mounted) return;
    final ride = _tracker.finish();
    if (ride == null) {
      _tracker.cancel();
      if (mounted) Navigator.of(context).maybePop();
      return;
    }
    final repository = context.read<RideRepository>();
    await repository.add(ride);
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Perjalanan tersimpan di riwayat.')),
    );
  }

  void _updateMediaSession() {
    final status = _tracker.status;
    if (status == RideStatus.recording || status == RideStatus.paused) {
      final elapsed = _tracker.elapsed;
      if (_notifiedStatus == status &&
          _notifiedSecond == elapsed.inSeconds) {
        return;
      }
      _notifiedStatus = status;
      _notifiedSecond = elapsed.inSeconds;
      final useMiles = context.read<SettingsController>().useMiles;
      final paused = status == RideStatus.paused;
      final subtitle =
          '${formatDistance(_tracker.distanceMeters, useMiles: useMiles)} • '
          '${formatDuration(elapsed)} • '
          '${speedValue(_tracker.currentSpeedMps, useMiles: useMiles)} '
          '${useMiles ? 'mph' : 'km/j'}';
      _mediaHandler.show(
        title: paused ? 'PERJALANAN DIJEDA' : 'SEDANG GOWES',
        subtitle: subtitle,
        elapsed: elapsed,
        playing: !paused,
      );
    } else if (_notifiedStatus != null) {
      _notifiedStatus = null;
      _notifiedSecond = -1;
      _mediaHandler.hide();
    }
  }

  void _handleTrackerChange() {
    if (!mounted) return;
    setState(() {});
    _updateMediaSession();
    if (!_follow) return;
    final target = _tracker.isCalibrating
        ? _tracker.currentPosition
        : (_tracker.status == RideStatus.recording && _tracker.hasPoints
            ? _tracker.points.last.latLng
            : null);
    if (target == null) return;
    try {
      final zoom = _mapController.camera.zoom;
      _mapController.move(target, zoom < 15.5 ? 16.5 : zoom);
    } catch (_) {
      // Peta belum siap; aman diabaikan.
    }
  }

  @override
  void dispose() {
    _mediaHandler.onPlay = null;
    _mediaHandler.onPause = null;
    _mediaHandler.onStop = null;
    _mediaHandler.hide();
    _tracker.removeListener(_handleTrackerChange);
    _tracker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final useMiles = settings.useMiles;
    final tracker = _tracker;
    final calibrating = tracker.status == RideStatus.calibrating;
    final paused = tracker.status == RideStatus.paused;
    final points = tracker.points;
    final current = tracker.currentPosition ??
        (points.isNotEmpty ? points.last.latLng : null);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Positioned.fill(
              child: RideMap(
                points: points,
                styleIndex: settings.mapStyleIndex,
                current: current,
                controller: _mapController,
                fitToTrack: false,
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  child: Row(
                    children: <Widget>[
                      _MapButton(
                        icon: Icons.close_rounded,
                        onTap: _confirmExit,
                        tooltip: 'Tutup',
                      ),
                      const Spacer(),
                      _StatusChip(tracker: tracker),
                      const SizedBox(width: 8),
                      _MapButton(
                        icon: Icons.my_location_rounded,
                        tooltip: 'Ikuti posisi',
                        active: _follow,
                        onTap: () {
                          setState(() => _follow = true);
                          if (current != null) {
                            try {
                              _mapController.move(current, 16.5);
                            } catch (_) {}
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (tracker.error != null)
              Positioned.fill(child: _GpsErrorOverlay(tracker: tracker)),
            Positioned(
              left: 14,
              right: 14,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final screenHeight = MediaQuery.sizeOf(context).height;
                    final compact = screenHeight < 540;
                    final buttonHeight = compact ? 46.0 : 58.0;
                    final panel = calibrating
                        ? _CalibrationPanel(tracker: tracker, compact: compact)
                        : GlassPanel(
                      radius: 24,
                      padding: compact
                          ? const EdgeInsets.fromLTRB(14, 11, 14, 11)
                          : const EdgeInsets.fromLTRB(20, 18, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              CyclingAnimation(
                                active: !paused,
                                speedMps: tracker.currentSpeedMps,
                                width: compact ? 32 : 42,
                                color: paused
                                    ? AppColors.orange
                                    : AppColors.lime,
                              ),
                              SizedBox(width: compact ? 5 : 7),
                              Text(
                                paused
                                    ? 'PERJALANAN DIJEDA'
                                    : 'SEDANG GOWES',
                                style: TextStyle(
                                  fontSize: compact ? 9 : 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.6,
                                  color: paused
                                      ? AppColors.orange
                                      : AppColors.lime,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: compact ? 3 : 6),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: <Widget>[
                              Text(
                                distanceValue(
                                  tracker.distanceMeters,
                                  useMiles: useMiles,
                                  decimals: 2,
                                ),
                                style: TextStyle(
                                  fontSize: compact ? 32 : 52,
                                  height: 1,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -2,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                distanceUnit(useMiles: useMiles),
                                style: TextStyle(
                                  fontSize: compact ? 12 : 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white70,
                                ),
                              ),
                            ],
                          ),
                          SizedBox(height: compact ? 7 : 14),
                          Row(
                            children: <Widget>[
                              _LiveMetric(
                                label: 'Durasi',
                                value: formatDuration(tracker.elapsed),
                                compact: compact,
                              ),
                              _LiveMetric(
                                label: 'Kecepatan',
                                value:
                                    '${speedValue(tracker.currentSpeedMps, useMiles: useMiles)} ${useMiles ? 'mph' : 'km/j'}',
                                compact: compact,
                              ),
                              _LiveMetric(
                                label: 'Elevasi',
                                value: formatElevation(tracker.elevationGainMeters),
                                compact: compact,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                    final buttons = calibrating
                        ? SizedBox(
                            width: double.infinity,
                            height: buttonHeight,
                            child: FilledButton.icon(
                              onPressed:
                                  tracker.isAccurate ? _startRide : null,
                              style: FilledButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                disabledBackgroundColor:
                                    Colors.white.withValues(alpha: 0.14),
                                disabledForegroundColor: Colors.white60,
                              ),
                              icon: Icon(
                                tracker.isAccurate
                                    ? Icons.play_arrow_rounded
                                    : Icons.gps_fixed_rounded,
                              ),
                              label: Text(
                                tracker.isAccurate
                                    ? 'MULAI GOWES'
                                    : 'MENUNGGU GPS AKURAT',
                              ),
                            ),
                          )
                        : Row(
                      children: <Widget>[
                        Expanded(
                          child: SizedBox(
                            height: buttonHeight,
                            child: FilledButton.icon(
                              onPressed: _togglePause,
                              style: FilledButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF0A0C0F).withValues(alpha: 0.72),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.16),
                                ),
                              ),
                              icon: Icon(
                                paused
                                    ? Icons.play_arrow_rounded
                                    : Icons.pause_rounded,
                              ),
                              label: Text(paused ? 'LANJUT' : 'JEDA'),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: buttonHeight,
                            child: FilledButton.icon(
                              onPressed: _confirmFinish,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                              ),
                              icon: const Icon(Icons.flag_rounded),
                              label: const Text('SELESAI'),
                            ),
                          ),
                        ),
                      ],
                    );
                    final content = Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        panel,
                        SizedBox(height: compact ? 8 : 12),
                        buttons,
                      ],
                    );
                    // Sisakan ruang untuk baris tombol atas agar tidak tumpang tindih.
                    final maxPanelHeight = math.max(0.0, constraints.maxHeight - 68);
                    return ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxPanelHeight),
                      child: SingleChildScrollView(
                        reverse: true,
                        padding: const EdgeInsets.only(bottom: 12),
                        child: content,
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _startRide() {
    if (_tracker.isCalibrating && _tracker.isAccurate) {
      _tracker.start();
    }
  }

  void _togglePause() {
    if (_tracker.status == RideStatus.recording) {
      _tracker.pause();
    } else if (_tracker.status == RideStatus.paused) {
      _tracker.resume();
      setState(() => _follow = true);
    }
  }

  Future<void> _confirmExit() async {
    final calibrating = _tracker.isCalibrating;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(calibrating ? 'Tutup halaman?' : 'Batalkan perjalanan?'),
        content: Text(
          calibrating
              ? 'Rekaman belum dimulai.'
              : 'Rekaman yang belum disimpan akan hilang.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Lanjut gowes'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Buang'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      _tracker.cancel();
      Navigator.of(context).pop();
    }
  }

  Future<void> _confirmFinish() async {
    final finish = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Selesaikan perjalanan?'),
        content: Text(
          'Jarak ${formatDistance(_tracker.distanceMeters, useMiles: context.read<SettingsController>().useMiles)} '
          'dalam ${formatDuration(_tracker.elapsed)}.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Belum'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
    if (finish != true || !mounted) return;

    final Ride? ride = _tracker.finish();
    if (!mounted) return;
    if (ride == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perjalanan terlalu pendek untuk disimpan.')),
      );
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => RideSummaryScreen(ride: ride)),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.tracker});

  final RideTracker tracker;

  @override
  Widget build(BuildContext context) {
    final String label;
    final Color color;
    if (tracker.isCalibrating) {
      if (tracker.isSimulating) {
        label = 'MODE SIMULASI';
        color = AppColors.sky;
      } else if (tracker.isAccurate) {
        label = 'GPS SIAP';
        color = AppColors.lime;
      } else {
        label = 'KALIBRASI GPS…';
        color = AppColors.orange;
      }
    } else if (tracker.isSimulating) {
      label = 'MODE SIMULASI';
      color = AppColors.sky;
    } else if (tracker.gpsLocked) {
      label = 'GPS AKTIF';
      color = AppColors.lime;
    } else {
      label = 'MENCARI GPS…';
      color = AppColors.orange;
    }
    return GlassPanel(
      radius: 30,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? AppColors.lime : Colors.black.withValues(alpha: 0.62),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              size: 21,
              color: active ? AppColors.ink : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _CalibrationPanel extends StatelessWidget {
  const _CalibrationPanel({required this.tracker, required this.compact});

  final RideTracker tracker;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ready = tracker.isAccurate;
    final accuracy = tracker.accuracyMeters;
    final threshold = RideTracker.accurateThresholdMeters.round();
    final accuracyLabel = accuracy == null ? '--' : '± ${accuracy.round()} m';
    final String hint;
    if (ready) {
      hint = 'Posisi sudah akurat. Tekan MULAI GOWES untuk mulai merekam.';
    } else if (accuracy == null) {
      hint = 'Mencari sinyal GPS. Tunggu sampai akurasi ≤ $threshold m.';
    } else {
      hint = 'Tunggu sampai akurasi ≤ $threshold m. Tetap di area terbuka.';
    }
    return GlassPanel(
      radius: 24,
      padding: compact
          ? const EdgeInsets.fromLTRB(14, 11, 14, 11)
          : const EdgeInsets.fromLTRB(20, 18, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'KALIBRASI POSISI',
            style: TextStyle(
              fontSize: compact ? 9 : 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
              color: ready ? AppColors.lime : AppColors.orange,
            ),
          ),
          SizedBox(height: compact ? 3 : 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                accuracyLabel,
                style: TextStyle(
                  fontSize: compact ? 32 : 46,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.5,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'akurasi GPS',
                style: TextStyle(
                  fontSize: compact ? 11 : 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white70,
                ),
              ),
            ],
          ),
          SizedBox(height: compact ? 7 : 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(
                ready ? Icons.check_circle_rounded : Icons.my_location_rounded,
                size: compact ? 16 : 18,
                color: ready ? AppColors.lime : AppColors.orange,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hint,
                  style: TextStyle(
                    fontSize: compact ? 11 : 12,
                    height: 1.35,
                    color: Colors.white70,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LiveMetric extends StatelessWidget {
  const _LiveMetric({required this.label, required this.value, this.compact = false});

  final String label;
  final String value;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: compact ? 8 : 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: Colors.white54,
            ),
          ),
          SizedBox(height: compact ? 2 : 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 13 : 15,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _GpsErrorOverlay extends StatelessWidget {
  const _GpsErrorOverlay({required this.tracker});

  final RideTracker tracker;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.66),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Panel(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(Icons.location_off_rounded, size: 38),
                const SizedBox(height: 12),
                const Text(
                  'GPS tidak tersedia',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  tracker.error ?? 'Terjadi kesalahan saat membaca lokasi.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12.5, height: 1.45),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: tracker.enableSimulation,
                    icon: const Icon(Icons.auto_awesome_rounded),
                    label: const Text('PAKAI MODE SIMULASI'),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: tracker.prepare,
                    child: const Text('Coba lagi'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
