const List<String> _monthsLong = <String>[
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

const List<String> _monthsShort = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

const List<String> _daysLong = <String>[
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];

const double metersPerMile = 1609.344;

/// Contoh: "12,4 km" atau "7,7 mi".
String formatDistance(double meters, {bool useMiles = false, int decimals = 2}) {
  if (meters < 0) meters = 0;
  if (useMiles) {
    final miles = meters / metersPerMile;
    return '${miles.toStringAsFixed(decimals)} mi';
  }
  if (meters < 1000 && meters > 0) return '${meters.round()} m';
  return '${(meters / 1000).toStringAsFixed(decimals)} km';
}

/// Jarak ringkas tanpa satuan, mis. "12,4".
String distanceValue(double meters, {bool useMiles = false, int decimals = 1}) {
  final value = useMiles ? meters / metersPerMile : meters / 1000;
  return value.toStringAsFixed(decimals);
}

String distanceUnit({bool useMiles = false}) => useMiles ? 'mi' : 'km';

String formatSpeed(double metersPerSecond, {bool useMiles = false}) {
  final value = useMiles ? metersPerSecond * 2.236936 : metersPerSecond * 3.6;
  return '${value.toStringAsFixed(1)} ${useMiles ? 'mph' : 'km/j' }';
}

String speedValue(double metersPerSecond, {bool useMiles = false}) {
  final value = useMiles ? metersPerSecond * 2.236936 : metersPerSecond * 3.6;
  return value.toStringAsFixed(1);
}

/// Contoh: "1:04:22" atau "12:08".
String formatDuration(Duration duration) {
  final total = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) return '$hours:$mm:$ss';
  return '$mm:$ss';
}

/// Contoh: "1j 24m".
String formatDurationWords(Duration duration) {
  final total = duration.inMinutes;
  final hours = total ~/ 60;
  final minutes = total % 60;
  if (hours <= 0) return '${minutes}m';
  return '${hours}j ${minutes}m';
}

String formatElevation(double meters) => '${meters.round()} m';

String formatDateLong(DateTime date) {
  final day = _daysLong[(date.weekday - 1) % 7];
  return '$day, ${date.day} ${_monthsLong[(date.month - 1) % 12]} ${date.year}';
}

String formatDateShort(DateTime date) =>
    '${date.day} ${_monthsShort[(date.month - 1) % 12]} ${date.year}';

String formatDateCompact(DateTime date) =>
    '${date.day}/${date.month}/${date.year % 100}';

String formatClock(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

String formatClockSeconds(DateTime date) =>
    '${formatClock(date)}:${date.second.toString().padLeft(2, '0')}';

String defaultRideName(DateTime startedAt, {bool useMiles = false}) {
  final hour = startedAt.hour;
  if (hour < 4) return 'Gowes Malam';
  if (hour < 11) return 'Gowes Pagi';
  if (hour < 15) return 'Gowes Siang';
  if (hour < 18) return 'Gowes Sore';
  return 'Gowes Malam';
}
