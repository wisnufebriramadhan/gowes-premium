/// Sumber tile peta open source (tanpa API key).
class MapStyleOption {
  const MapStyleOption({
    required this.name,
    required this.description,
    required this.urlTemplate,
    required this.attribution,
  });

  final String name;
  final String description;
  final String urlTemplate;
  final String attribution;
}

const List<MapStyleOption> mapStyles = <MapStyleOption>[
  MapStyleOption(
    name: 'OpenStreetMap',
    description: 'Peta jalan standar komunitas OSM.',
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    attribution: '© OpenStreetMap contributors',
  ),
  MapStyleOption(
    name: 'Humanitarian',
    description: 'Gaya HOT, kontras tinggi untuk rute kota.',
    urlTemplate: 'https://tile.openstreetmap.fr/hot/{z}/{x}/{y}.png',
    attribution: '© OpenStreetMap contributors, HOT',
  ),
  MapStyleOption(
    name: 'OpenTopoMap',
    description: 'Topografi: cocok untuk melihat tanjakan.',
    urlTemplate: 'https://tile.opentopomap.org/{z}/{x}/{y}.png',
    attribution: '© OpenStreetMap contributors, SRTM | © OpenTopoMap (CC-BY-SA)',
  ),
];

MapStyleOption mapStyleAt(int index) {
  if (index < 0 || index >= mapStyles.length) return mapStyles.first;
  return mapStyles[index];
}

/// Override tile server lewat konfigurasi build, tanpa mengubah kode.
/// Contoh: flutter build apk --dart-define=GOWES_TILE_URL=https://.../{z}/{x}/{y}.png
const String tileUrlOverride = String.fromEnvironment('GOWES_TILE_URL');
const String tileAttributionOverride =
    String.fromEnvironment('GOWES_TILE_ATTRIBUTION');

bool get hasCustomTileServer => tileUrlOverride.isNotEmpty;

String effectiveTileUrl(MapStyleOption style) =>
    hasCustomTileServer ? tileUrlOverride : style.urlTemplate;

String effectiveAttribution(MapStyleOption style) =>
    tileAttributionOverride.isNotEmpty
        ? tileAttributionOverride
        : style.attribution;

String effectiveStyleName(MapStyleOption style) =>
    hasCustomTileServer ? 'Tile kustom' : style.name;
