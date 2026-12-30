import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import '../models/transit_models.dart';

class LocalTransitRepository {
  static const _distance = Distance();

  Future<List<RouteMetadata>> loadRoutes() async {
    final raw = await rootBundle.loadString('assets/data/routes_metadata.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => RouteMetadata.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Landmark>> loadLandmarks() async {
    final raw = await rootBundle.loadString('assets/data/landmarks.json');
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((item) => Landmark.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<LoadedVariantGeometry> loadVariantGeometry(RouteVariant variant) async {
    final raw = await rootBundle.loadString(variant.assetPath);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    final polylines = _extractPolylines(decoded);

    double meters = 0;
    for (final line in polylines) {
      for (int i = 1; i < line.length; i++) {
        meters += _distance.as(LengthUnit.Meter, line[i - 1], line[i]);
      }
    }

    return LoadedVariantGeometry(
      variant: variant,
      polylines: polylines,
      distanceKm: double.parse((meters / 1000).toStringAsFixed(2)),
    );
  }

  List<List<LatLng>> _extractPolylines(Map<String, dynamic> geoJson) {
    final result = <List<LatLng>>[];
    final type = geoJson['type'] as String?;

    if (type == 'FeatureCollection') {
      final features = geoJson['features'] as List<dynamic>? ?? [];
      for (final f in features) {
        final geom = (f as Map<String, dynamic>)['geometry'] as Map<String, dynamic>?;
        if (geom != null) {
          result.addAll(_parseGeometry(geom));
        }
      }
    } else if (type == 'Feature') {
      final geom = geoJson['geometry'] as Map<String, dynamic>?;
      if (geom != null) {
        result.addAll(_parseGeometry(geom));
      }
    } else {
      result.addAll(_parseGeometry(geoJson));
    }

    return result;
  }

  List<List<LatLng>> _parseGeometry(Map<String, dynamic> geom) {
    final type = geom['type'] as String?;
    final coords = geom['coordinates'];
    if (coords is! List) return [];

    if (type == 'LineString') {
      final pts = _parsePositions(coords);
      return pts.length >= 2 ? [pts] : [];
    }

    if (type == 'MultiLineString') {
      final lines = <List<LatLng>>[];
      for (final part in coords) {
        if (part is List) {
          final pts = _parsePositions(part);
          if (pts.length >= 2) lines.add(pts);
        }
      }
      return lines;
    }

    return [];
  }

  List<LatLng> _parsePositions(List<dynamic> positions) {
    final points = <LatLng>[];
    for (final pos in positions) {
      if (pos is List && pos.length >= 2) {
        final lng = (pos[0] as num).toDouble();
        final lat = (pos[1] as num).toDouble();
        points.add(LatLng(lat, lng));
      }
    }
    return points;
  }
}
