import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:llegaya_mobile/core/geo/route_matcher.dart';
import 'package:llegaya_mobile/data/models/transit_models.dart';

void main() {
  const sampleRoute = RouteMetadata(
    id: 'linea-test',
    codigo: 'Línea Test',
    empresa: 'Transportes Test',
    colores: ['#2563EB'],
    descripcionVisual: 'Combi azul',
    tarifas: RouteFares(general: 1.0),
    horarioAprox: '06:00 - 21:00',
    frecuenciaMin: 5,
    estado: 'activa',
    variantes: [
      RouteVariant(
        id: 'ida',
        tipo: RouteSegmentType.ida,
        etiqueta: 'Ida',
        geojsonUrl: '/data/geojson/test-ida.geojson',
      ),
    ],
    ultimaVerificacion: '2026-12-30',
  );

  // Trazo recto de oeste a este en Cajamarca (~2 km)
  final idaLine = [
    const LatLng(-7.1600, -78.5150),
    const LatLng(-7.1600, -78.5050),
    const LatLng(-7.1600, -78.4950),
  ];

  final routeWithGeom = RouteWithGeometries(
    route: sampleRoute,
    geometries: [
      LoadedVariantGeometry(
        variant: sampleRoute.variantes.first,
        polylines: [idaLine],
        distanceKm: 2.2,
      ),
    ],
  );

  test('encuentra ruta directa respetando el sentido de circulación', () {
    final matches = findDirectMatches(
      origin: const LatLng(-7.1605, -78.5140), // ~55m al sur del inicio
      destination: const LatLng(-7.1595, -78.4960), // ~55m al norte del final
      originLabel: 'Inicio',
      destinationLabel: 'Fin',
      allRoutes: [routeWithGeom],
    );

    expect(matches, hasLength(1));
    expect(matches.first.walkToBoardingMeters, lessThan(100));
    expect(matches.first.walkFromAlightingMeters, lessThan(100));
    expect(matches.first.ridePolyline.length, greaterThanOrEqualTo(2));
  });

  test('descarta variante si el viaje va en sentido contrario', () {
    final matches = findDirectMatches(
      origin: const LatLng(-7.1600, -78.4960),
      destination: const LatLng(-7.1600, -78.5140),
      originLabel: 'Fin',
      destinationLabel: 'Inicio',
      allRoutes: [routeWithGeom],
    );

    expect(matches, isEmpty);
  });

  test('findRoutesNearPoint filtra correctamente por distancia máxima', () {
    final near = findRoutesNearPoint(
      point: const LatLng(-7.1608, -78.5050), // ~90m
      allRoutes: [routeWithGeom],
      maxDistanceMeters: 350,
    );
    final far = findRoutesNearPoint(
      point: const LatLng(-7.1700, -78.5050), // >1 km
      allRoutes: [routeWithGeom],
      maxDistanceMeters: 350,
    );

    expect(near, hasLength(1));
    expect(near.first.distanceMeters, lessThan(120));
    expect(far, isEmpty);
  });
}
