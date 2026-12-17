import '../utils/geo.dart';
import 'track_point.dart';

/// Rekaman satu perjalanan gowes beserta statistik turunannya.
class Ride {
  Ride({
    required this.id,
    required this.name,
    required this.startedAt,
    required this.endedAt,
    required this.activeSeconds,
    required this.points,
  });

  final String id;
  final String name;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Detik bergerak (tanpa waktu jeda).
  final int activeSeconds;
  final List<TrackPoint> points;

  static const double _riderWeightKg = 72;

  Ride withName(String newName) => Ride(
        id: id,
        name: newName,
        startedAt: startedAt,
        endedAt: endedAt,
        activeSeconds: activeSeconds,
        points: points,
      );

  Duration get elapsed => endedAt.difference(startedAt);

  Duration get activeDuration => Duration(seconds: activeSeconds);

  double get distanceMeters {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += haversineMeters(
        points[i - 1].latitude,
        points[i - 1].longitude,
        points[i].latitude,
        points[i].longitude,
      );
    }
    return total;
  }

  double get averageSpeedMps {
    final seconds = activeSeconds > 0 ? activeSeconds : elapsed.inSeconds;
    if (seconds <= 0) return 0;
    return distanceMeters / seconds;
  }

  double get maxSpeedMps {
    var max = 0.0;
    for (final point in points) {
      if (point.speed > max) max = point.speed;
    }
    return max;
  }

  double get elevationGainMeters {
    var gain = 0.0;
    for (var i = 1; i < points.length; i++) {
      final delta = points[i].elevation - points[i - 1].elevation;
      if (delta > 1.0 && delta < 25.0) gain += delta;
    }
    return gain;
  }

  int get calories {
    final seconds = activeSeconds > 0 ? activeSeconds : elapsed.inSeconds;
    final hours = seconds / 3600.0;
    final kmh = averageSpeedMps * 3.6;
    final met = kmh < 16 ? 6.0 : (kmh < 20 ? 8.0 : (kmh < 25 ? 10.0 : 12.0));
    return (met * 3.5 * _riderWeightKg / 200.0 * hours * 60).round();
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'name': name,
        'startedAt': startedAt.millisecondsSinceEpoch,
        'endedAt': endedAt.millisecondsSinceEpoch,
        'activeSeconds': activeSeconds,
        'points': points.map((point) => point.toJson()).toList(),
      };

  factory Ride.fromJson(Map<String, dynamic> json) {
    final rawPoints = (json['points'] as List<dynamic>? ?? <dynamic>[]);
    return Ride(
      id: json['id'] as String? ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: json['name'] as String? ?? 'Perjalanan',
      startedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['startedAt'] as num?)?.toInt() ?? 0,
      ),
      endedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['endedAt'] as num?)?.toInt() ?? 0,
      ),
      activeSeconds: (json['activeSeconds'] as num?)?.toInt() ?? 0,
      points: rawPoints
          .whereType<Map<String, dynamic>>()
          .map(TrackPoint.fromJson)
          .toList(growable: false),
    );
  }
}
