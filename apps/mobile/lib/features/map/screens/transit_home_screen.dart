import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/cajamarca.dart';
import '../../../core/geo/route_matcher.dart';
import '../../../core/theme/baja_theme.dart';
import '../../../data/models/transit_models.dart';
import '../../../data/services/location_service.dart';
import '../../../shared/widgets/baja_components.dart';
import '../../planner/screens/trip_planner_screen.dart';
import '../../route_detail/screens/route_detail_screen.dart';
import '../providers/transit_providers.dart';
import '../widgets/direction_arrow_markers.dart';
import '../widgets/landmark_detail_sheet.dart';

class TransitHomeScreen extends ConsumerStatefulWidget {
  const TransitHomeScreen({super.key});

  @override
  ConsumerState<TransitHomeScreen> createState() => _TransitHomeScreenState();
}

class _TransitHomeScreenState extends ConsumerState<TransitHomeScreen> {
  final MapController _mapController = MapController();

  void _fitRouteBounds(
    List<LoadedVariantGeometry> geometries,
    Set<String> hiddenIds,
  ) {
    final points = <LatLng>[];
    for (final geom in geometries) {
      if (hiddenIds.contains(geom.variant.id)) continue;
      for (final line in geom.polylines) {
        points.addAll(line);
      }
    }
    if (points.length < 2) return;
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.fromLTRB(32, 110, 32, 300),
        maxZoom: 16,
      ),
    );
  }

  void _fitTripBounds(TripMatch trip) {
    final points = <LatLng>[
      trip.origin,
      trip.destination,
      ...trip.ridePolyline,
    ];
    if (points.length < 2) return;
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.fromLTRB(36, 110, 36, 300),
        maxZoom: 16.5,
      ),
    );
  }

  void _openPlanner([String? initialDestination]) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TripPlannerScreen(
          initialDestination: initialDestination,
        ),
      ),
    );
  }

  void _openRouteDetail(RouteMetadata route, {TripMatch? tripMatch}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RouteDetailScreen(route: route, tripMatch: tripMatch),
      ),
    );
  }

  void _openLandmarkDetail(Landmark landmark) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LandmarkDetailScreen(landmark: landmark),
      ),
    );
  }

  void _selectQuickLandmark(
    Landmark landmark,
    List<RouteWithGeometries> allRoutes,
  ) {
    ref.read(selectedQuickLandmarkIdProvider.notifier).state = landmark.id;
    _mapController.move(landmark.posicion, 15.0);

    final nearby = findRoutesNearPoint(
      point: landmark.posicion,
      allRoutes: allRoutes,
      maxDistanceMeters: 350,
    );
    if (nearby.isNotEmpty) {
      ref.read(activeTripProvider.notifier).state = null;
      ref.read(hiddenVariantIdsProvider.notifier).state = {};
      ref.read(selectedRouteIdProvider.notifier).state = nearby.first.route.id;
    }
  }

  Future<void> _centerOnUserLocation() async {
    final loc = await ref.read(userLocationProvider.notifier).refresh();
    if (!mounted) return;
    _mapController.move(loc.position, 15.2);
    if (!loc.isRealGps && loc.statusMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(loc.statusMessage!),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final landmarks = ref.watch(landmarksProvider).valueOrNull ?? [];
    final allRoutesWithGeom =
        ref.watch(allRoutesWithGeometriesProvider).valueOrNull ?? [];
    final selectedRoute = ref.watch(selectedRouteProvider);
    final geometriesAsync = ref.watch(selectedRouteGeometriesProvider);
    final showLandmarks = ref.watch(showLandmarksProvider);
    final hiddenVariantIds = ref.watch(hiddenVariantIdsProvider);
    final activeQuickLandmarkId = ref.watch(selectedQuickLandmarkIdProvider);
    final activeTrip = ref.watch(activeTripProvider);
    final mapStyle = ref.watch(mapStyleProvider);
    final userLoc =
        ref.watch(userLocationProvider).valueOrNull ?? UserLocationState.fallback;

    ref.listen<AsyncValue<List<LoadedVariantGeometry>>>(
      selectedRouteGeometriesProvider,
      (_, next) {
        if (ref.read(activeTripProvider) != null) return;
        final data = next.valueOrNull;
        if (data != null && data.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _fitRouteBounds(data, ref.read(hiddenVariantIdsProvider));
          });
        }
      },
    );

    ref.listen<TripMatch?>(activeTripProvider, (_, next) {
      if (next != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _fitTripBounds(next);
        });
      }
    });

    final geometries = geometriesAsync.valueOrNull ?? [];

    final polylines = <Polyline>[];
    final routeMarkers = <Marker>[];

    if (activeTrip != null) {
      // Modo viaje activo: destaca el tramo exacto en combi + caminatas
      for (final geom in geometries) {
        if (hiddenVariantIds.contains(geom.variant.id)) continue;
        for (final line in geom.polylines) {
          polylines.add(
            Polyline(
              points: line,
              strokeWidth: 3.0,
              color: BajaColors.azulCobalto.withValues(alpha: 0.4),
            ),
          );
        }
      }

      polylines.add(
        Polyline(
          points: activeTrip.ridePolyline,
          strokeWidth: 11.5,
          color: BajaColors.cianElectrico.withValues(alpha: 0.25),
        ),
      );
      polylines.add(
        Polyline(
          points: activeTrip.ridePolyline,
          strokeWidth: 5.0,
          color: BajaColors.cianElectrico,
        ),
      );

      if (activeTrip.walkToBoardingMeters > 15) {
        polylines.add(
          Polyline(
            points: [activeTrip.origin, activeTrip.boardingPoint],
            strokeWidth: 3,
            color: BajaColors.amarilloSol.withValues(alpha: 0.85),
            pattern: const StrokePattern.dotted(spacingFactor: 2.0),
          ),
        );
      }
      if (activeTrip.walkFromAlightingMeters > 15) {
        polylines.add(
          Polyline(
            points: [activeTrip.alightingPoint, activeTrip.destination],
            strokeWidth: 3,
            color: BajaColors.fucsiaChicha.withValues(alpha: 0.85),
            pattern: const StrokePattern.dotted(spacingFactor: 2.0),
          ),
        );
      }

      routeMarkers.addAll(
        buildDirectionArrowMarkers(
          polyline: activeTrip.ridePolyline,
          color: BajaColors.cianElectrico,
        ),
      );

      routeMarkers.addAll([
        Marker(
          point: activeTrip.boardingPoint,
          width: 78,
          height: 40,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: BajaColors.negroCarbon.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(BajaRadius.full),
                  border: Border.all(color: BajaColors.cianElectrico),
                ),
                child: Text(
                  'Sube aquí',
                  style: BajaTextStyles.labelSm.copyWith(
                    fontSize: 10,
                    color: BajaColors.cianElectrico,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: BajaColors.cianElectrico,
                  shape: BoxShape.circle,
                  border: Border.all(color: BajaColors.negroCarbon, width: 2.5),
                ),
              ),
            ],
          ),
        ),
        Marker(
          point: activeTrip.alightingPoint,
          width: 78,
          height: 40,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: BajaColors.negroCarbon.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(BajaRadius.full),
                  border: Border.all(color: BajaColors.amarilloSol),
                ),
                child: Text(
                  '¡Baja aquí!',
                  style: BajaTextStyles.labelSm.copyWith(
                    fontSize: 10,
                    color: BajaColors.amarilloSol,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: BajaColors.amarilloSol,
                  shape: BoxShape.circle,
                  border: Border.all(color: BajaColors.negroCarbon, width: 2.5),
                ),
              ),
            ],
          ),
        ),
        Marker(
          point: activeTrip.destination,
          width: 24,
          height: 24,
          child: Container(
            decoration: BoxDecoration(
              color: BajaColors.fucsiaChicha,
              shape: BoxShape.circle,
              border: Border.all(color: BajaColors.negroCarbon, width: 2.5),
            ),
            child: const Icon(
              Icons.flag_rounded,
              size: 13,
              color: BajaColors.blanco,
            ),
          ),
        ),
      ]);
    } else {
      for (int i = 0; i < geometries.length; i++) {
        final geom = geometries[i];
        if (hiddenVariantIds.contains(geom.variant.id)) continue;
        final isPrimary = i == 0;
        final color =
            isPrimary ? BajaColors.cianElectrico : BajaColors.azulCobalto;

        for (final line in geom.polylines) {
          polylines.add(
            Polyline(
              points: line,
              strokeWidth: isPrimary ? 10.5 : 8,
              color: color.withValues(alpha: 0.22),
            ),
          );
          polylines.add(
            Polyline(
              points: line,
              strokeWidth: isPrimary ? 4.5 : 3.5,
              color: color,
            ),
          );
        }

        if (isPrimary &&
            geom.polylines.isNotEmpty &&
            geom.polylines.first.isNotEmpty) {
          for (final line in geom.polylines) {
            routeMarkers.addAll(
              buildDirectionArrowMarkers(
                polyline: line,
                color: BajaColors.cianElectrico,
              ),
            );
          }
          final start = geom.polylines.first.first;
          final end = geom.polylines.last.last;
          routeMarkers.add(
            Marker(
              point: start,
              width: 18,
              height: 18,
              child: Container(
                decoration: BoxDecoration(
                  color: BajaColors.mapaFondo,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: BajaColors.cianElectrico,
                    width: 3,
                  ),
                ),
              ),
            ),
          );
          routeMarkers.add(
            Marker(
              point: end,
              width: 18,
              height: 18,
              child: Container(
                decoration: BoxDecoration(
                  color: BajaColors.cianElectrico,
                  shape: BoxShape.circle,
                  border: Border.all(color: BajaColors.mapaFondo, width: 2.5),
                ),
              ),
            ),
          );
        }
      }
    }

    // Chips rápidos prioritarios (UNC, Real Plaza, Plaza de Armas, Baños del Inca)
    const preferredIds = ['unc', 'real-plaza', 'plaza-de-armas', 'banos-del-inca'];
    final quickLandmarks = <Landmark>[];
    for (final id in preferredIds) {
      final found = landmarks.where((l) => l.id == id).firstOrNull;
      if (found != null) quickLandmarks.add(found);
    }
    if (quickLandmarks.isEmpty) {
      quickLandmarks.addAll(landmarks.take(4));
    }

    return Scaffold(
      backgroundColor: mapStyle.backgroundColor,
      body: Stack(
        children: [
          // 1. Mapa a pantalla completa (oscuro o claro)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: kCajamarcaCenter,
              initialZoom: kDefaultZoom,
              minZoom: 11,
              maxZoom: 19,
              backgroundColor: mapStyle.backgroundColor,
            ),
            children: [
              TileLayer(
                urlTemplate: mapStyle.tileUrl,
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'pe.baja.mobile',
                maxNativeZoom: 19,
              ),
              PolylineLayer(polylines: polylines),
              MarkerLayer(markers: routeMarkers),
              // Punto del usuario (GPS real o fallback) con halo Amarillo Sol
              MarkerLayer(
                markers: [
                  Marker(
                    point: userLoc.position,
                    width: 44,
                    height: 44,
                    child: Center(
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: BajaColors.amarilloSol.withValues(alpha: 0.28),
                        ),
                        child: Center(
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: BajaColors.amarilloSol,
                              border: Border.all(
                                color: BajaColors.negroCarbon,
                                width: 2.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (showLandmarks)
                MarkerLayer(
                  markers: landmarks.map((lm) {
                    final isSelected = lm.id == activeQuickLandmarkId;
                    return Marker(
                      point: lm.posicion,
                      width: 42,
                      height: 42,
                      child: GestureDetector(
                        onTap: () => _openLandmarkDetail(lm),
                        child: Center(
                          child: Container(
                            width: isSelected ? 34 : 28,
                            height: isSelected ? 34 : 28,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? BajaColors.amarilloSol
                                  : BajaColors.grafito,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSelected
                                    ? BajaColors.negroCarbon
                                    : BajaColors.cianElectrico
                                        .withValues(alpha: 0.7),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: (isSelected
                                          ? BajaColors.amarilloSol
                                          : Colors.black)
                                      .withValues(alpha: 0.35),
                                  blurRadius: 10,
                                ),
                              ],
                            ),
                            child: Icon(
                              landmarkCategoryIcon(lm.categoria),
                              size: isSelected ? 18 : 14,
                              color: isSelected
                                  ? BajaColors.negroCarbon
                                  : BajaColors.blanco,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),

          // 2. Cabecera superior flotante: Logo ¡Baja! + Pill GPS/Cajamarca
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                BajaSpacing.pageMargin,
                BajaSpacing.md,
                BajaSpacing.pageMargin,
                0,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: BajaColors.grafito.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(BajaRadius.full),
                      border: Border.all(color: BajaColors.bordeSutil),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: Image.asset(
                      'assets/branding/logo_baja.png',
                      height: 28,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => Text(
                        '¡Baja!',
                        style: BajaTextStyles.titleMd.copyWith(
                          color: BajaColors.amarilloSol,
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () {
                          _mapController.move(kCajamarcaCenter, kDefaultZoom);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: BajaColors.grafito.withValues(alpha: 0.92),
                            borderRadius:
                                BorderRadius.circular(BajaRadius.full),
                            border: Border.all(color: BajaColors.bordeSutil),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.35),
                                blurRadius: 14,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: userLoc.isRealGps
                                      ? BajaColors.success
                                      : BajaColors.amarilloSol,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              const Text(
                                'Cajamarca',
                                style: BajaTextStyles.labelSm,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      BajaCircleIconButton(
                        icon: mapStyle == BajaMapStyle.dark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        iconColor: BajaColors.amarilloSol,
                        size: 40,
                        tooltip: mapStyle == BajaMapStyle.dark
                            ? 'Cambiar a mapa claro (para sol)'
                            : 'Cambiar a mapa nocturno',
                        onPressed: () {
                          ref.read(mapStyleProvider.notifier).toggle();
                        },
                      ),
                      const SizedBox(width: 6),
                      BajaCircleIconButton(
                        icon: Icons.my_location_rounded,
                        iconColor: userLoc.isRealGps
                            ? BajaColors.amarilloSol
                            : BajaColors.blanco,
                        size: 40,
                        tooltip: 'Centrar en mi ubicación GPS',
                        onPressed: _centerOnUserLocation,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 3. Zona inferior flotante (encima del dock compartido)
          Positioned(
            left: BajaSpacing.pageMargin,
            right: BajaSpacing.pageMargin,
            bottom: 92,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (activeTrip != null)
                  // Tarjeta de Viaje en curso
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: BajaColors.grafito,
                      borderRadius: BorderRadius.circular(BajaRadius.card),
                      border: Border.all(
                        color: BajaColors.cianElectrico.withValues(alpha: 0.7),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: BajaColors.cianElectrico
                                    .withValues(alpha: 0.18),
                                borderRadius:
                                    BorderRadius.circular(BajaRadius.full),
                              ),
                              child: Text(
                                'VIAJE ACTIVO · ${activeTrip.route.codigo.toUpperCase()}',
                                style: BajaTextStyles.labelSm.copyWith(
                                  fontSize: 10,
                                  color: BajaColors.cianElectrico,
                                ),
                              ),
                            ),
                            const Spacer(),
                            GestureDetector(
                              onTap: () {
                                ref.read(activeTripProvider.notifier).state =
                                    null;
                                ref
                                    .read(hiddenVariantIdsProvider.notifier)
                                    .state = {};
                              },
                              child: Text(
                                'Finalizar',
                                style: BajaTextStyles.labelSm.copyWith(
                                  color: BajaColors.fucsiaChicha,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Hacia ${activeTrip.destinationLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: BajaTextStyles.titleMd,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Subes a ${activeTrip.walkToBoardingMeters.round()} m · Bajas a ${activeTrip.walkFromAlightingMeters.round()} m · ~${activeTrip.estimatedTotalMinutes} min',
                          style: BajaTextStyles.bodySm.copyWith(
                            fontFeatures: BajaTextStyles.tabularFeatures,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // 3A. Barra de búsqueda flotante -> abre Planifica tu viaje
                  GestureDetector(
                    onTap: () => _openPlanner(),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                      decoration: BoxDecoration(
                        color: BajaColors.grafito,
                        borderRadius: BorderRadius.circular(BajaRadius.card),
                        border: Border.all(color: BajaColors.bordeSutil),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.45),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '¿A dónde vas hoy?',
                              style: BajaTextStyles.bodyMd.copyWith(
                                color: BajaColors.grisPlata,
                              ),
                            ),
                          ),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: BajaColors.fucsiaChicha,
                              borderRadius:
                                  BorderRadius.circular(BajaRadius.md),
                            ),
                            child: const Icon(
                              Icons.search_rounded,
                              color: BajaColors.blanco,
                              size: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: BajaSpacing.md),

                  // 3B. Chips horizontales de destinos rápidos
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: quickLandmarks.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 6),
                      itemBuilder: (context, index) {
                        final lm = quickLandmarks[index];
                        final isSelected = lm.id == activeQuickLandmarkId;
                        final label =
                            lm.alias.isNotEmpty ? lm.alias.first : lm.nombre;
                        return GestureDetector(
                          onTap: () {
                            if (isSelected) {
                              _openLandmarkDetail(lm);
                            } else {
                              _selectQuickLandmark(lm, allRoutesWithGeom);
                            }
                          },
                          child: AnimatedContainer(
                            duration: BajaDurations.stateChange,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: BajaColors.grafito,
                              borderRadius:
                                  BorderRadius.circular(BajaRadius.full),
                              border: Border.all(
                                color: isSelected
                                    ? BajaColors.fucsiaChicha
                                    : BajaColors.bordeSutil,
                              ),
                            ),
                            child: Center(
                              child: Text(label, style: BajaTextStyles.labelSm),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: BajaSpacing.md),

                  // 3C. Tarjeta compacta de ruta cercana / seleccionada
                  if (selectedRoute != null)
                    InkWell(
                      onTap: () => _openRouteDetail(selectedRoute),
                      borderRadius: BorderRadius.circular(BajaRadius.card),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: BajaColors.grafito,
                          borderRadius: BorderRadius.circular(BajaRadius.card),
                          border: Border.all(color: BajaColors.bordeSutil),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.45),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 44,
                              decoration: BoxDecoration(
                                color: routeAccentColor(selectedRoute),
                                borderRadius:
                                    BorderRadius.circular(BajaRadius.full),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${selectedRoute.codigo} · S/ ${selectedRoute.tarifas.general.toStringAsFixed(2)}',
                                    style: BajaTextStyles.titleMd.copyWith(
                                      fontFeatures:
                                          BajaTextStyles.tabularFeatures,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    (selectedRoute.letreroFrontal ??
                                            selectedRoute.descripcionVisual)
                                        .replaceAll(' - ', ' · ')
                                        .toUpperCase(),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: BajaTextStyles.bodySm,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: BajaColors.amarilloSol,
                                borderRadius:
                                    BorderRadius.circular(BajaRadius.sm),
                              ),
                              child: Text(
                                '${selectedRoute.frecuenciaMin} min',
                                style: BajaTextStyles.labelSm.copyWith(
                                  color: BajaColors.negroCarbon,
                                  fontFeatures: BajaTextStyles.tabularFeatures,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
