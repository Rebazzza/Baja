import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/baja_theme.dart';

const Distance _arrowDist = Distance();

/// Genera marcadores de flechas direccionales espaciados a lo largo de una
/// polilínea para indicar visualmente el sentido de circulación.
List<Marker> buildDirectionArrowMarkers({
  required List<LatLng> polyline,
  required Color color,
  double intervalMeters = 480,
}) {
  if (polyline.length < 2) return const [];

  final markers = <Marker>[];
  double accumulated = intervalMeters * 0.45;

  for (int i = 0; i < polyline.length - 1; i++) {
    final a = polyline[i];
    final b = polyline[i + 1];
    final segMeters = _arrowDist.as(LengthUnit.Meter, a, b);
    if (segMeters < 12) continue;

    accumulated += segMeters;
    if (accumulated >= intervalMeters) {
      final mid = LatLng(
        (a.latitude + b.latitude) / 2,
        (a.longitude + b.longitude) / 2,
      );
      final cosLat = math.cos(mid.latitude * math.pi / 180.0);
      final dx = (b.longitude - a.longitude) * cosLat;
      final dy = b.latitude - a.latitude;
      // Icons.navigation_rounded apunta hacia arriba (norte = 0 rad)
      final angleRad = math.atan2(dx, dy);

      markers.add(
        Marker(
          point: mid,
          width: 18,
          height: 18,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: angleRad,
              child: Container(
                decoration: BoxDecoration(
                  color: BajaColors.negroCarbon.withValues(alpha: 0.78),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.navigation_rounded,
                  size: 13,
                  color: color,
                ),
              ),
            ),
          ),
        ),
      );

      accumulated = 0;
    }
  }

  return markers;
}
