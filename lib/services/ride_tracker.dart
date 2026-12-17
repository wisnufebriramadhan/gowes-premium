import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/ride.dart';
import '../models/track_point.dart';
import '../utils/formatters.dart';
import '../utils/geo.dart';

enum RideStatus { idle, calibrating, recording, paused, finished }

/// Mesin pencatat perjalanan: menerima GPS atau menghasilkan rute simulasi.
class RideTracker extends ChangeNotifier {
  RideTracker({bool simulate = false}) : _simulate = simulate;

  static const double _maxReasonableJumpMeters = 150;
  static const double _maxReasonableSpeedMps = 35.0;
  static const double _minElevationStep = 1.0;

  /// Titik GPS dengan akurasi lebih buruk dari ini diabaikan saat merekam.
  static const double maxAccuracyMeters = 30.0;

  /// Faktor penghalusan elevasi (exponential smoothing).
  static const double _elevationSmoothing = 0.25;

  /// Batas akurasi GPS (meter) agar posisi dianggap siap direkam.
  static const double accurateThresholdMeters = 20.0;

  final List<TrackPoint> _points = <TrackPoint>[];

  bool _simulate;
  RideStatus _status = RideStatus.idle;
  DateTime? _startedAt;
  DateTime? _pausedAt;
  Duration _pausedAccum = Duration.zero;
  double _distanceMeters = 0;
  double _elevationGain = 0;
  double _currentSpeed = 0;
  double _maxSpeed = 0;
  String? _error;
  bool _gpsLocked = false;
  LatLng? _currentPosition;
  double? _accuracyMeters;
  double _lastAltitude = 0;
  double? _smoothedElevation;

  Timer? _uiTicker;
  Timer? _simTimer;
  StreamSubscription<Position>? _positionSub;

  double _simLatitude = -6.9175;
  double _simLongitude = 107.6191;
  double _simHeading = 0.55;

  List<TrackPoint> get points => List<TrackPoint>.unmodifiable(_points);
  RideStatus get status => _status;
  bool get isSimulating => _simulate;
  bool get gpsLocked => _gpsLocked;
  String? get error => _error;
  double get distanceMeters => _distanceMeters;
  double get elevationGainMeters => _elevationGain;
  double get currentSpeedMps => _currentSpeed;
  double get maxSpeedMps => _maxSpeed;
  DateTime? get startedAt => _startedAt;
  bool get hasPoints => _points.isNotEmpty;
  LatLng? get currentPosition => _currentPosition;
  double? get accuracyMeters => _accuracyMeters;
  bool get isCalibrating => _status == RideStatus.calibrating;
  bool get isAccurate =>
      _accuracyMeters != null && _accuracyMeters! <= accurateThresholdMeters;

  Duration get elapsed {
    final startedAt = _startedAt;
    if (startedAt == null) return Duration.zero;
    final end = _status == RideStatus.paused
        ? (_pausedAt ?? DateTime.now())
        : DateTime.now();
    final value = end.difference(startedAt) - _pausedAccum;
    return value.isNegative ? Duration.zero : value;
  }

  /// Siapkan halaman peta dan kalibrasi posisi tanpa merekam.
  Future<void> prepare() async {
    _stopTimers();
    _resetState();
    _status = RideStatus.calibrating;
    notifyListeners();

    if (_simulate) {
      _gpsLocked = true;
      _currentPosition = LatLng(_simLatitude, _simLongitude);
      _accuracyMeters = 4;
      _lastAltitude = 768;
      notifyListeners();
      return;
    }
    await _startRealGps();
  }

  /// Mulai rekaman dari posisi hasil kalibrasi.
  Future<void> start() async {
    final wasCalibrating = _status == RideStatus.calibrating;
    if (!wasCalibrating) {
      _resetState();
    }
    _error = null;
    _startedAt = DateTime.now();
    _status = RideStatus.recording;
    _uiTicker ??= Timer.periodic(
      const Duration(milliseconds: 500),
      (_) => notifyListeners(),
    );

    if (_simulate) {
      _gpsLocked = true;
      if (wasCalibrating) {
        _seedStartPoint();
      }
      notifyListeners();
      _startSimulation();
      return;
    }

    notifyListeners();
    if (wasCalibrating) {
      _seedStartPoint();
      notifyListeners();
      if (_positionSub == null) {
        await _startRealGps();
      }
    } else {
      await _startRealGps();
    }
  }

  void _seedStartPoint() {
    final position = _currentPosition;
    if (position == null || _points.isNotEmpty) return;
    _addPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      elevation: _lastAltitude,
      speed: 0,
      time: DateTime.now(),
      accuracy: _accuracyMeters ?? 0,
    );
  }

  Future<void> _startRealGps() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _error = 'Layanan lokasi belum aktif. Aktifkan GPS perangkat, '
            'atau coba mode simulasi.';
        _gpsLocked = false;
        notifyListeners();
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _error = 'Izin lokasi ditolak. Aplikasi butuh izin lokasi untuk '
            'merekam perjalanan.';
        _gpsLocked = false;
        notifyListeners();
        return;
      }

      _positionSub = Geolocator.getPositionStream(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
          intervalDuration: const Duration(seconds: 1),
          foregroundNotificationConfig: const ForegroundNotificationConfig(
            notificationTitle: 'Gowes Premium',
            notificationText: 'Merekam perjalanan gowes Anda',
            notificationChannelName: 'Perekaman lokasi',
            enableWakeLock: true,
            setOngoing: true,
          ),
        ),
      ).listen(
        _onPosition,
        onError: (Object error) {
          _error = 'Gagal membaca GPS: $error';
          notifyListeners();
        },
      );

      final position = await Geolocator.getCurrentPosition(
        locationSettings: AndroidSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5,
        ),
      );
      _onPosition(position);
    } catch (error) {
      _error = 'GPS tidak tersedia di perangkat ini. Gunakan mode simulasi.';
      _gpsLocked = false;
      notifyListeners();
    }
  }

  /// Pindah ke mode simulasi saat GPS asli gagal.
  void enableSimulation() {
    _simulate = true;
    _error = null;
    _positionSub?.cancel();
    _positionSub = null;
    _simTimer?.cancel();
    _simTimer = null;
    if (_status == RideStatus.recording) {
      _gpsLocked = true;
      _startSimulation();
      notifyListeners();
      return;
    }
    _stopTimers();
    _resetState();
    _status = RideStatus.calibrating;
    _gpsLocked = true;
    _currentPosition = LatLng(_simLatitude, _simLongitude);
    _accuracyMeters = 4;
    _lastAltitude = 768;
    notifyListeners();
  }

  void _startSimulation() {
    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(seconds: 1), (_) => _simulationTick());
  }

  void _simulationTick() {
    if (_status != RideStatus.recording) return;
    final now = DateTime.now();
    final millis = now.millisecondsSinceEpoch.toDouble();
    final speed = 7.0 + 1.6 * math.sin(millis / 9000) + 0.9 * math.sin(millis / 2300);
    _simHeading += 0.0028 * math.sin(millis / 5200) + 0.0009;
    final step = math.max(1.5, speed) * 1.0;
    _simLatitude += (step * math.cos(_simHeading)) / 111320.0;
    _simLongitude += (step * math.sin(_simHeading)) /
        (111320.0 * math.cos(_simLatitude * math.pi / 180.0));
    final elevation = 768 + 9 * math.sin(_simHeading * 2.4) + 4 * math.sin(millis / 40000);
    _addPoint(
      latitude: _simLatitude,
      longitude: _simLongitude,
      elevation: elevation,
      speed: speed,
      time: now,
      accuracy: 4,
    );
  }

  void _onPosition(Position position) {
    if (_status == RideStatus.calibrating) {
      _gpsLocked = true;
      _error = null;
      _currentPosition = LatLng(position.latitude, position.longitude);
      _accuracyMeters = position.accuracy;
      _lastAltitude = position.altitude.isFinite ? position.altitude : 0;
      notifyListeners();
      return;
    }
    if (_status != RideStatus.recording) return;
    _gpsLocked = true;
    _currentPosition = LatLng(position.latitude, position.longitude);
    _accuracyMeters = position.accuracy;
    _lastAltitude = position.altitude.isFinite ? position.altitude : _lastAltitude;
    // Abaikan titik yang akurasinya buruk agar jalur dan jarak tetap bersih.
    if (!position.accuracy.isFinite || position.accuracy > maxAccuracyMeters) {
      notifyListeners();
      return;
    }
    final speed = position.speed.isFinite && position.speed > -1
        ? math.max(0.0, position.speed)
        : null;
    _addPoint(
      latitude: position.latitude,
      longitude: position.longitude,
      elevation: position.altitude,
      speed: speed,
      time: DateTime.now(),
      accuracy: position.accuracy,
    );
  }

  void _addPoint({
    required double latitude,
    required double longitude,
    required double elevation,
    required double? speed,
    required DateTime time,
    double accuracy = 0,
  }) {
    if (_points.isNotEmpty) {
      final last = _points.last;
      final delta = haversineMeters(
        last.latitude,
        last.longitude,
        latitude,
        longitude,
      );
      final seconds = math.max(
        0.001,
        time.difference(last.time).inMilliseconds / 1000.0,
      );
      // Buang loncatan posisi dan kecepatan yang tidak wajar.
      if (delta > _maxReasonableJumpMeters || delta / seconds > _maxReasonableSpeedMps) {
        return;
      }
      if (delta < 2 && speed == null) return;

      _distanceMeters += delta;
      // Haluskan elevasi sebelum menghitung total tanjakan.
      final previousSmoothed = _smoothedElevation;
      final smoothed = previousSmoothed == null
          ? elevation
          : previousSmoothed + _elevationSmoothing * (elevation - previousSmoothed);
      if (elevation > 0 && previousSmoothed != null) {
        final elevationDelta = smoothed - previousSmoothed;
        if (elevationDelta > _minElevationStep && elevationDelta < 25) {
          _elevationGain += elevationDelta;
        }
      }
      _smoothedElevation = smoothed;
      final measured = (speed != null && speed > 0.4) ? speed : delta / seconds;
      _currentSpeed = measured;
      if (measured > _maxSpeed) _maxSpeed = measured;
    } else {
      _currentSpeed = speed ?? 0;
      _smoothedElevation = elevation;
    }

    _points.add(
      TrackPoint(
        latitude: latitude,
        longitude: longitude,
        elevation: elevation,
        speed: _currentSpeed,
        time: time,
        accuracy: accuracy,
      ),
    );
    notifyListeners();
  }

  void pause() {
    if (_status != RideStatus.recording) return;
    _status = RideStatus.paused;
    _pausedAt = DateTime.now();
    _currentSpeed = 0;
    notifyListeners();
  }

  void resume() {
    if (_status != RideStatus.paused) return;
    final pausedAt = _pausedAt;
    if (pausedAt != null) {
      _pausedAccum += DateTime.now().difference(pausedAt);
    }
    _pausedAt = null;
    _status = RideStatus.recording;
    notifyListeners();
  }

  /// Selesaikan rekaman menjadi [Ride]. Null bila titik terlalu sedikit.
  Ride? finish() {
    if (_points.length < 2 || _startedAt == null) {
      cancel();
      return null;
    }
    final active = elapsed;
    final endedAt = DateTime.now();
    final ride = Ride(
      id: endedAt.microsecondsSinceEpoch.toString(),
      name: defaultRideName(_startedAt!),
      startedAt: _startedAt!,
      endedAt: endedAt,
      activeSeconds: math.max(1, active.inSeconds),
      points: List<TrackPoint>.of(_points),
    );
    _status = RideStatus.finished;
    _stopTimers();
    notifyListeners();
    return ride;
  }

  void cancel() {
    _stopTimers();
    _resetState();
    _status = RideStatus.idle;
    notifyListeners();
  }

  void _stopTimers() {
    _uiTicker?.cancel();
    _uiTicker = null;
    _simTimer?.cancel();
    _simTimer = null;
    _positionSub?.cancel();
    _positionSub = null;
  }

  void _resetState() {
    _points.clear();
    _distanceMeters = 0;
    _elevationGain = 0;
    _currentSpeed = 0;
    _maxSpeed = 0;
    _pausedAccum = Duration.zero;
    _pausedAt = null;
    _error = null;
    _gpsLocked = false;
    _currentPosition = null;
    _accuracyMeters = null;
    _lastAltitude = 0;
    _smoothedElevation = null;
  }

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }
}
