import 'dart:math' as math;
import 'package:latlong2/latlong.dart';
import '../../data/models/transit_models.dart';

const Distance _haversine = Distance();

class RouteWithGeometries {
  const RouteWithGeometries({
    required this.route,
    required this.geometries,
  });

  final RouteMetadata route;
  final List<LoadedVariantGeometry> geometries;
}

class PolylineProjection {
  const PolylineProjection({
    required this.projectedPoint,
    required this.distanceMeters,
    required this.segmentIndex,
    required this.t,
    required this.distanceAlongRouteMeters,
  });

  final LatLng projectedPoint;
  final double distanceMeters;
  final int segmentIndex;
  final double t;
  final double distanceAlongRouteMeters;
}

class TripMatch {
  const TripMatch({
    required this.route,
    required this.variant,
    required this.variantIndex,
    required this.origin,
    required this.destination,
    required this.originLabel,
    required this.destinationLabel,
    required this.boardingPoint,
    required this.alightingPoint,
    required this.walkToBoardingMeters,
    required this.walkFromAlightingMeters,
    required this.rideDistanceMeters,
    required this.ridePolyline,
    required this.estimatedRideMinutes,
    required this.estimatedWalkMinutes,
  });

  final RouteMetadata route;
  final RouteVariant variant;
  final int variantIndex;
  final LatLng origin;
  final LatLng destination;
  final String originLabel;
  final String destinationLabel;
  final LatLng boardingPoint;
  final LatLng alightingPoint;
  final double walkToBoardingMeters;
  final double walkFromAlightingMeters;
  final double rideDistanceMeters;
  final List<LatLng> ridePolyline;
  final int estimatedRideMinutes;
  final int estimatedWalkMinutes;

  double get totalWalkMeters => walkToBoardingMeters + walkFromAlightingMeters;
  int get estimatedTotalMinutes => estimatedRideMinutes + estimatedWalkMinutes;
  bool get isDirect => totalWalkMeters <= 250;
}

class NearbyRouteMatch {
  const NearbyRouteMatch({
    required this.route,
    required this.variant,
    required this.variantIndex,
    required this.distanceMeters,
    required this.closestPoint,
  });

  final RouteMetadata route;
  final RouteVariant variant;
  final int variantIndex;
  final double distanceMeters;
  final LatLng closestPoint;
}

/// Proyecta un punto [target] sobre el segmento más cercano de [polyline].
PolylineProjection? projectPointOntoPolyline(
  LatLng target,
  List<LatLng> polyline,
) {
  if (polyline.length < 2) return null;

  final cosLat = math.cos(target.latitude * math.pi / 180.0);
  double bestDist = double.infinity;
  LatLng bestPoint = polyline.first;
  int bestSegIdx = 0;
  double bestT = 0;
  double bestAlong = 0;

  double accumulated = 0;

  for (int i = 0; i < polyline.length - 1; i++) {
    final a = polyline[i];
    final b = polyline[i + 1];

    final ax = a.longitude * cosLat;
    final ay = a.latitude;
    final bx = b.longitude * cosLat;
    final by = b.latitude;
    final px = target.longitude * cosLat;
    final py = target.latitude;

    final abx = bx - ax;
    final aby = by - ay;
    final abLenSq = abx * abx + aby * aby;

    double t = 0;
    if (abLenSq > 1e-16) {
      t = ((px - ax) * abx + (py - ay) * aby) / abLenSq;
      t = t.clamp(0.0, 1.0);
    }

    final proj = LatLng(
      a.latitude + (b.latitude - a.latitude) * t,
      a.longitude + (b.longitude - a.longitude) * t,
    );

    final segLenMeters = _haversine.as(LengthUnit.Meter, a, b);
    final distMeters = _haversine.as(LengthUnit.Meter, target, proj);

    if (distMeters < bestDist) {
      bestDist = distMeters;
      bestPoint = proj;
      bestSegIdx = i;
      bestT = t;
      bestAlong = accumulated + segLenMeters * t;
    }

    accumulated += segLenMeters;
  }

  return PolylineProjection(
    projectedPoint: bestPoint,
    distanceMeters: bestDist,
    segmentIndex: bestSegIdx,
    t: bestT,
    distanceAlongRouteMeters: bestAlong,
  );
}

double _polylineLengthMeters(List<LatLng> polyline) {
  double total = 0;
  for (int i = 1; i < polyline.length; i++) {
    total += _haversine.as(LengthUnit.Meter, polyline[i - 1], polyline[i]);
  }
  return total;
}

List<LatLng> _slicePolyline(
  List<LatLng> polyline,
  PolylineProjection start,
  PolylineProjection end, {
  required bool wrapAround,
}) {
  final result = <LatLng>[start.projectedPoint];

  if (!wrapAround) {
    for (int i = start.segmentIndex + 1; i <= end.segmentIndex; i++) {
      result.add(polyline[i]);
    }
    result.add(end.projectedPoint);
    return result;
  }

  // Para rutas circulares donde el destino queda "antes" del inicio del GeoJSON
  for (int i = start.segmentIndex + 1; i < polyline.length; i++) {
    result.add(polyline[i]);
  }
  for (int i = 0; i <= end.segmentIndex; i++) {
    result.add(polyline[i]);
  }
  result.add(end.projectedPoint);
  return result;
}

/// Encuentra todas las rutas directas cuyas variantes pasen cerca de [origin] y
/// [destination] respetando el sentido de circulación.
List<TripMatch> findDirectMatches({
  required LatLng origin,
  required LatLng destination,
  required String originLabel,
  required String destinationLabel,
  required List<RouteWithGeometries> allRoutes,
  double maxWalkMeters = 450,
}) {
  final directDist = _haversine.as(LengthUnit.Meter, origin, destination);
  if (directDist < 60) return const [];

  final matches = <TripMatch>[];

  for (final item in allRoutes) {
    TripMatch? bestForRoute;

    for (int vIdx = 0; vIdx < item.geometries.length; vIdx++) {
      final geom = item.geometries[vIdx];
      final isCircular = geom.variant.tipo == RouteSegmentType.circular;

      for (final line in geom.polylines) {
        if (line.length < 2) continue;

        final originProj = projectPointOntoPolyline(origin, line);
        final destProj = projectPointOntoPolyline(destination, line);
        if (originProj == null || destProj == null) continue;

        if (originProj.distanceMeters > maxWalkMeters ||
            destProj.distanceMeters > maxWalkMeters) {
          continue;
        }

        final totalLineLen = _polylineLengthMeters(line);
        double rideDistMeters;
        bool wrapAround = false;

        if (destProj.distanceAlongRouteMeters >
            originProj.distanceAlongRouteMeters + 50) {
          rideDistMeters =
              destProj.distanceAlongRouteMeters - originProj.distanceAlongRouteMeters;
        } else if (isCircular &&
            totalLineLen > 100 &&
            originProj.distanceAlongRouteMeters >
                destProj.distanceAlongRouteMeters + 50) {
          wrapAround = true;
          rideDistMeters = (totalLineLen - originProj.distanceAlongRouteMeters) +
              destProj.distanceAlongRouteMeters;
        } else {
          // Sentido inverso o demasiado cerca en la misma calle
          continue;
        }

        final ridePolyline = _slicePolyline(
          line,
          originProj,
          destProj,
          wrapAround: wrapAround,
        );

        final totalWalkMeters =
            originProj.distanceMeters + destProj.distanceMeters;
        // Velocidad peatonal urbana ~75 m/min (4.5 km/h)
        final walkMinutes = totalWalkMeters < 50
            ? 0
            : math.max(1, (totalWalkMeters / 75.0).round());
        // Velocidad promedio de combi en Cajamarca ~18 km/h (300 m/min)
        final rideMinutes = math.max(2, (rideDistMeters / 300.0).round());

        final candidate = TripMatch(
          route: item.route,
          variant: geom.variant,
          variantIndex: vIdx,
          origin: origin,
          destination: destination,
          originLabel: originLabel,
          destinationLabel: destinationLabel,
          boardingPoint: originProj.projectedPoint,
          alightingPoint: destProj.projectedPoint,
          walkToBoardingMeters: originProj.distanceMeters,
          walkFromAlightingMeters: destProj.distanceMeters,
          rideDistanceMeters: rideDistMeters,
          ridePolyline: ridePolyline,
          estimatedRideMinutes: rideMinutes,
          estimatedWalkMinutes: walkMinutes,
        );

        if (bestForRoute == null ||
            candidate.estimatedTotalMinutes < bestForRoute.estimatedTotalMinutes ||
            (candidate.estimatedTotalMinutes ==
                    bestForRoute.estimatedTotalMinutes &&
                candidate.totalWalkMeters < bestForRoute.totalWalkMeters)) {
          bestForRoute = candidate;
        }
      }
    }

    if (bestForRoute != null) {
      matches.add(bestForRoute);
    }
  }

  matches.sort((a, b) {
    final cmpTime = a.estimatedTotalMinutes.compareTo(b.estimatedTotalMinutes);
    if (cmpTime != 0) return cmpTime;
    return a.totalWalkMeters.compareTo(b.totalWalkMeters);
  });

  return matches;
}

/// Encuentra qué rutas pasan físicamente a menos de [maxDistanceMeters] de un
/// punto (por ejemplo un Landmark de Cajamarca).
List<NearbyRouteMatch> findRoutesNearPoint({
  required LatLng point,
  required List<RouteWithGeometries> allRoutes,
  double maxDistanceMeters = 350,
}) {
  final results = <NearbyRouteMatch>[];

  for (final item in allRoutes) {
    NearbyRouteMatch? closest;

    for (int vIdx = 0; vIdx < item.geometries.length; vIdx++) {
      final geom = item.geometries[vIdx];
      for (final line in geom.polylines) {
        final proj = projectPointOntoPolyline(point, line);
        if (proj == null || proj.distanceMeters > maxDistanceMeters) continue;
        if (closest == null || proj.distanceMeters < closest.distanceMeters) {
          closest = NearbyRouteMatch(
            route: item.route,
            variant: geom.variant,
            variantIndex: vIdx,
            distanceMeters: proj.distanceMeters,
            closestPoint: proj.projectedPoint,
          );
        }
      }
    }

    if (closest != null) {
      results.add(closest);
    }
  }

  results.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
  return results;
}
