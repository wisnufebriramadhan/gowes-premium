import '../models/ride.dart';

/// Buat isi file GPX 1.1 dari satu perjalanan.
String buildGpx(Ride ride) {
  final buffer = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<gpx version="1.1" creator="Gowes Premium" '
      'xmlns="http://www.topografix.com/GPX/1/1">',
    )
    ..writeln('  <metadata>')
    ..writeln('    <name>${_escapeXml(ride.name)}</name>')
    ..writeln(
      '    <time>${ride.startedAt.toUtc().toIso8601String()}</time>',
    )
    ..writeln('  </metadata>')
    ..writeln('  <trk>')
    ..writeln('    <name>${_escapeXml(ride.name)}</name>')
    ..writeln('    <type>cycling</type>')
    ..writeln('    <trkseg>');

  for (final point in ride.points) {
    buffer.writeln(
      '      <trkpt lat="${point.latitude.toStringAsFixed(6)}" '
      'lon="${point.longitude.toStringAsFixed(6)}">',
    );
    if (point.elevation != 0) {
      buffer.writeln(
        '        <ele>${point.elevation.toStringAsFixed(1)}</ele>',
      );
    }
    buffer.writeln(
      '        <time>${point.time.toUtc().toIso8601String()}</time>',
    );
    buffer.writeln('      </trkpt>');
  }

  buffer
    ..writeln('    </trkseg>')
    ..writeln('  </trk>')
    ..writeln('</gpx>');
  return buffer.toString();
}

/// Nama file GPX yang aman, mis. gowes-2026-12-17-0815.gpx.
String gpxFileName(Ride ride) {
  final t = ride.startedAt;
  String two(int value) => value.toString().padLeft(2, '0');
  return 'gowes-${t.year}-${two(t.month)}-${two(t.day)}-'
      '${two(t.hour)}${two(t.minute)}.gpx';
}

String _escapeXml(String value) => value
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');
