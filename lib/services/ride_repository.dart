import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/ride.dart';
import 'storage_service.dart';

/// Daftar perjalanan tersimpan beserta rekap statistik.
class RideRepository extends ChangeNotifier {
  RideRepository(this._storage) {
    _load();
  }

  static const String _key = 'rides.v1';

  final StorageService _storage;
  final List<Ride> _rides = <Ride>[];

  /// Perjalanan terbaru lebih dulu.
  List<Ride> get rides => List<Ride>.unmodifiable(_rides);

  bool get isEmpty => _rides.isEmpty;

  void _load() {
    final raw = _storage.readString(_key);
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        _rides
          ..clear()
          ..addAll(
            decoded
                .whereType<Map<String, dynamic>>()
                .map(Ride.fromJson)
                .where((ride) => ride.points.isNotEmpty),
          );
        _sort();
      }
    } catch (error) {
      debugPrint('Gagal memuat perjalanan: $error');
    }
  }

  void _sort() {
    _rides.sort((a, b) => b.startedAt.compareTo(a.startedAt));
  }

  Future<void> _persist() async {
    final payload = jsonEncode(_rides.map((ride) => ride.toJson()).toList());
    await _storage.writeString(_key, payload);
  }

  Future<void> add(Ride ride) async {
    _rides.add(ride);
    _sort();
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    _rides.removeWhere((ride) => ride.id == id);
    notifyListeners();
    await _persist();
  }

  Future<void> rename(String id, String name) async {
    final index = _rides.indexWhere((ride) => ride.id == id);
    if (index == -1) return;
    _rides[index] = _rides[index].withName(name);
    notifyListeners();
    await _persist();
  }

  Ride? byId(String id) {
    for (final ride in _rides) {
      if (ride.id == id) return ride;
    }
    return null;
  }

  int get totalRides => _rides.length;

  double get totalDistanceMeters =>
      _rides.fold(0.0, (sum, ride) => sum + ride.distanceMeters);

  double get totalElevationMeters =>
      _rides.fold(0.0, (sum, ride) => sum + ride.elevationGainMeters);

  Duration get totalDuration => _rides.fold(
        Duration.zero,
        (sum, ride) => sum + ride.activeDuration,
      );

  double get totalCalories =>
      _rides.fold(0.0, (sum, ride) => sum + ride.calories);

  /// Awal minggu (Senin, pukul 00:00).
  static DateTime startOfWeek(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - 1));
  }

  double distanceThisWeek(DateTime now) {
    final start = startOfWeek(now);
    final end = start.add(const Duration(days: 7));
    return _rides
        .where((ride) => !ride.startedAt.isBefore(start) && ride.startedAt.isBefore(end))
        .fold(0.0, (sum, ride) => sum + ride.distanceMeters);
  }

  int ridesThisWeek(DateTime now) {
    final start = startOfWeek(now);
    final end = start.add(const Duration(days: 7));
    return _rides
        .where((ride) => !ride.startedAt.isBefore(start) && ride.startedAt.isBefore(end))
        .length;
  }

  /// Jarak (meter) per minggu untuk [weeks] minggu terakhir, terlama dulu.
  List<double> weeklyDistances(DateTime now, int weeks) {
    final currentWeekStart = startOfWeek(now);
    return List<double>.generate(weeks, (index) {
      final start = currentWeekStart.subtract(Duration(days: 7 * (weeks - 1 - index)));
      final end = start.add(const Duration(days: 7));
      return _rides
          .where((ride) => !ride.startedAt.isBefore(start) && ride.startedAt.isBefore(end))
          .fold(0.0, (sum, ride) => sum + ride.distanceMeters);
    });
  }

  /// Tanggal awal minggu untuk label grafik.
  DateTime weekStartFor(DateTime now, int weeksAgo) {
    final currentWeekStart = startOfWeek(now);
    return currentWeekStart.subtract(Duration(days: 7 * weeksAgo));
  }

  Ride? get longestRide {
    if (_rides.isEmpty) return null;
    return _rides.reduce((a, b) => a.distanceMeters >= b.distanceMeters ? a : b);
  }

  Ride? get fastestRide {
    if (_rides.isEmpty) return null;
    return _rides.reduce((a, b) => a.averageSpeedMps >= b.averageSpeedMps ? a : b);
  }

  Ride? get biggestClimb {
    if (_rides.isEmpty) return null;
    return _rides.reduce(
      (a, b) => a.elevationGainMeters >= b.elevationGainMeters ? a : b,
    );
  }

  Ride? get longestDurationRide {
    if (_rides.isEmpty) return null;
    return _rides.reduce(
      (a, b) => a.activeDuration >= b.activeDuration ? a : b,
    );
  }

  Ride? get bestMaxSpeedRide {
    if (_rides.isEmpty) return null;
    return _rides.reduce((a, b) => a.maxSpeedMps >= b.maxSpeedMps ? a : b);
  }
}
