import 'dart:math' as math;

const double earthRadiusMeters = 6371000;

double _toRadians(double degrees) => degrees * math.pi / 180.0;

/// Jarak great-circle antara dua koordinat dalam meter.
double haversineMeters(double lat1, double lon1, double lat2, double lon2) {
  final dLat = _toRadians(lat2 - lat1);
  final dLon = _toRadians(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_toRadians(lat1)) *
          math.cos(_toRadians(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  return 2 * earthRadiusMeters * math.asin(math.min(1.0, math.sqrt(a)));
}
