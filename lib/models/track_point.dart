import 'package:latlong2/latlong.dart';

/// Satu titik rekaman GPS selama perjalanan.
class TrackPoint {
  const TrackPoint({
    required this.latitude,
    required this.longitude,
    required this.elevation,
    required this.speed,
    required this.time,
    this.accuracy = 0,
  });

  final double latitude;
  final double longitude;
  final double elevation;
  final double speed;
  final DateTime time;

  /// Akurasi horizontal GPS (meter). 0 bila tidak diketahui.
  final double accuracy;

  LatLng get latLng => LatLng(latitude, longitude);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'lat': latitude,
        'lng': longitude,
        'ele': elevation,
        'v': speed,
        't': time.millisecondsSinceEpoch,
        'acc': accuracy,
      };

  factory TrackPoint.fromJson(Map<String, dynamic> json) => TrackPoint(
        latitude: (json['lat'] as num).toDouble(),
        longitude: (json['lng'] as num).toDouble(),
        elevation: (json['ele'] as num?)?.toDouble() ?? 0,
        speed: (json['v'] as num?)?.toDouble() ?? 0,
        time: DateTime.fromMillisecondsSinceEpoch((json['t'] as num).toInt()),
        accuracy: (json['acc'] as num?)?.toDouble() ?? 0,
      );
}
