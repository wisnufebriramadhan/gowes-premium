import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/track_point.dart';
import '../theme.dart';
import '../utils/map_styles.dart';

/// Peta OpenStreetMap dengan jejak perjalanan.
class RideMap extends StatelessWidget {
  const RideMap({
    super.key,
    required this.points,
    required this.styleIndex,
    this.current,
    this.interactive = true,
    this.controller,
    this.fitToTrack = true,
    this.showStartMarker = true,
  });

  final List<TrackPoint> points;
  final int styleIndex;
  final LatLng? current;
  final bool interactive;
  final MapController? controller;
  final bool fitToTrack;
  final bool showStartMarker;

  @override
  Widget build(BuildContext context) {
    final style = mapStyleAt(styleIndex);
    final track = points.map((point) => point.latLng).toList(growable: false);
    final marker = current ?? (track.isNotEmpty ? track.last : null);
    final start = track.isNotEmpty ? track.first : null;

    CameraFit? fit;
    if (fitToTrack && track.length > 1 && current == null) {
      fit = CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(track),
        padding: const EdgeInsets.all(32),
      );
    }

    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: marker ?? const LatLng(-6.9175, 107.6191),
        initialZoom: fit == null ? 16 : 14,
        initialCameraFit: fit,
        backgroundColor: const Color(0xFF101418),
        interactionOptions: InteractionOptions(
          flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
        ),
        keepAlive: true,
      ),
      children: <Widget>[
        TileLayer(
          urlTemplate: effectiveTileUrl(style),
          userAgentPackageName: 'id.gowes.gowes_premium',
          maxZoom: 19,
        ),
        if (track.length > 1)
          PolylineLayer(
            polylines: <Polyline>[
              Polyline(
                points: track,
                strokeWidth: 5,
                color: AppColors.lime,
                borderStrokeWidth: 2,
                borderColor: const Color(0xB3000000),
              ),
            ],
          ),
        MarkerLayer(
          markers: <Marker>[
            if (showStartMarker && start != null)
              Marker(
                point: start,
                width: 20,
                height: 20,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.ink, width: 3),
                  ),
                ),
              ),
            if (marker != null)
              Marker(
                point: marker,
                width: 46,
                height: 46,
                child: const _CurrentPositionDot(),
              ),
          ],
        ),
        RichAttributionWidget(
          alignment: AttributionAlignment.bottomLeft,
          attributions: <SourceAttribution>[
            TextSourceAttribution(effectiveAttribution(style)),
          ],
        ),
      ],
    );
  }
}

class _CurrentPositionDot extends StatelessWidget {
  const _CurrentPositionDot();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.lime.withValues(alpha: 0.25),
          border: Border.all(color: AppColors.lime, width: 2.5),
        ),
        child: Center(
          child: Container(
            width: 12,
            height: 12,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.lime,
            ),
          ),
        ),
      ),
    );
  }
}
