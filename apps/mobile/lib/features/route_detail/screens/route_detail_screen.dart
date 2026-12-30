import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/cajamarca.dart';
import '../../../core/geo/route_matcher.dart';
import '../../../core/theme/baja_theme.dart';
import '../../../data/models/transit_models.dart';
import '../../../shared/widgets/baja_components.dart';
import '../../map/providers/transit_providers.dart';
import '../../map/widgets/direction_arrow_markers.dart';

class RouteDetailScreen extends ConsumerStatefulWidget {
  const RouteDetailScreen({
    super.key,
    required this.route,
    this.tripMatch,
  });

  final RouteMetadata route;
  final TripMatch? tripMatch;

  @override
  ConsumerState<RouteDetailScreen> createState() => _RouteDetailScreenState();
}

class _RouteDetailScreenState extends ConsumerState<RouteDetailScreen> {
  final MapController _mapController = MapController();
  late int _selectedVariantIndex;

  @override
  void initState() {
    super.initState();
    _selectedVariantIndex = widget.tripMatch?.variantIndex ?? 0;
  }

  void _fitActiveVariant(List<LoadedVariantGeometry> geometries) {
    final trip = widget.tripMatch;
    if (trip != null && _selectedVariantIndex == trip.variantIndex) {
      final points = <LatLng>[
        trip.origin,
        trip.destination,
        ...trip.ridePolyline,
      ];
      if (points.length >= 2) {
        _mapController.fitCamera(
          CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(points),
            padding: const EdgeInsets.fromLTRB(36, 76, 36, 42),
            maxZoom: 16.5,
          ),
        );
        return;
      }
    }

    if (geometries.isEmpty) return;
    final idx = _selectedVariantIndex.clamp(0, geometries.length - 1);
    final active = geometries[idx];
    final points = <LatLng>[];
    for (final line in active.polylines) {
      points.addAll(line);
    }
    if (points.length < 2) return;
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.fromLTRB(36, 76, 36, 42),
        maxZoom: 16,
      ),
    );
  }

  Color? _secondaryStripeColor(RouteMetadata route) {
    if (route.colores.length >= 2) {
      final second = parseHexColor(route.colores[1]);
      if (second != BajaColors.blanco) return second;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final trip = widget.tripMatch;
    final geometriesAsync = ref.watch(routeGeometriesByIdProvider(route.id));
    final favorites = ref.watch(favoriteRouteIdsProvider);
    final mapStyle = ref.watch(mapStyleProvider);
    final isFav = favorites.contains(route.id);

    ref.listen<AsyncValue<List<LoadedVariantGeometry>>>(
      routeGeometriesByIdProvider(route.id),
      (_, next) {
        final data = next.valueOrNull;
        if (data != null && data.isNotEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _fitActiveVariant(data);
          });
        }
      },
    );

    final geometries = geometriesAsync.valueOrNull ?? [];
    final safeIdx = route.variantes.isEmpty
        ? 0
        : _selectedVariantIndex.clamp(0, route.variantes.length - 1);
    final activeVariant =
        route.variantes.isNotEmpty ? route.variantes[safeIdx] : null;
    final activeGeom =
        geometries.length > safeIdx ? geometries[safeIdx] : null;
    final showingTripSegment = trip != null && safeIdx == trip.variantIndex;

    final polylines = <Polyline>[];
    final markers = <Marker>[];

    if (activeGeom != null) {
      for (final line in activeGeom.polylines) {
        if (showingTripSegment) {
          // Recorrido completo atenuado de contexto
          polylines.add(
            Polyline(
              points: line,
              strokeWidth: 3.0,
              color: BajaColors.azulCobalto.withValues(alpha: 0.45),
            ),
          );
        } else {
          // Halo neón cian
          polylines.add(
            Polyline(
              points: line,
              strokeWidth: 11,
              color: BajaColors.cianElectrico.withValues(alpha: 0.22),
            ),
          );
          // Trazo principal brillante
          polylines.add(
            Polyline(
              points: line,
              strokeWidth: 4.5,
              color: BajaColors.cianElectrico,
            ),
          );
        }
      }

      if (showingTripSegment) {
        // Tramo exacto en combi en Cian Eléctrico con halo
        polylines.add(
          Polyline(
            points: trip.ridePolyline,
            strokeWidth: 12,
            color: BajaColors.cianElectrico.withValues(alpha: 0.26),
          ),
        );
        polylines.add(
          Polyline(
            points: trip.ridePolyline,
            strokeWidth: 5,
            color: BajaColors.cianElectrico,
          ),
        );
        // Tramos caminando punteados (Origen -> Subida, Bajada -> Destino)
        if (trip.walkToBoardingMeters > 15) {
          polylines.add(
            Polyline(
              points: [trip.origin, trip.boardingPoint],
              strokeWidth: 3,
              color: BajaColors.amarilloSol.withValues(alpha: 0.85),
              pattern: const StrokePattern.dotted(spacingFactor: 2.0),
            ),
          );
        }
        if (trip.walkFromAlightingMeters > 15) {
          polylines.add(
            Polyline(
              points: [trip.alightingPoint, trip.destination],
              strokeWidth: 3,
              color: BajaColors.fucsiaChicha.withValues(alpha: 0.85),
              pattern: const StrokePattern.dotted(spacingFactor: 2.0),
            ),
          );
        }

        // Marcadores de dirección + subida y bajada
        markers.addAll(
          buildDirectionArrowMarkers(
            polyline: trip.ridePolyline,
            color: BajaColors.cianElectrico,
          ),
        );
        markers.addAll([
          Marker(
            point: trip.boardingPoint,
            width: 82,
            height: 44,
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
                  width: 14,
                  height: 14,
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
            point: trip.alightingPoint,
            width: 82,
            height: 44,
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
                  width: 16,
                  height: 16,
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
            point: trip.destination,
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
      } else if (activeGeom.polylines.isNotEmpty &&
          activeGeom.polylines.first.isNotEmpty) {
        for (final line in activeGeom.polylines) {
          markers.addAll(
            buildDirectionArrowMarkers(
              polyline: line,
              color: BajaColors.cianElectrico,
            ),
          );
        }
        final start = activeGeom.polylines.first.first;
        final end = activeGeom.polylines.last.last;
        markers.add(
          Marker(
            point: start,
            width: 24,
            height: 24,
            child: Container(
              decoration: BoxDecoration(
                color: BajaColors.cianElectrico,
                shape: BoxShape.circle,
                border: Border.all(color: BajaColors.negroCarbon, width: 3),
              ),
            ),
          ),
        );
        markers.add(
          Marker(
            point: end,
            width: 30,
            height: 30,
            child: Container(
              decoration: BoxDecoration(
                color: BajaColors.amarilloSol,
                shape: BoxShape.circle,
                border: Border.all(color: BajaColors.negroCarbon, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: BajaColors.amarilloSol.withValues(alpha: 0.45),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Icon(
                Icons.flag_rounded,
                size: 15,
                color: BajaColors.negroCarbon,
              ),
            ),
          ),
        );
      }
    }

    final ledText = (route.letreroFrontal != null && route.letreroFrontal!.isNotEmpty)
        ? route.letreroFrontal!.replaceAll(' - ', ' · ')
        : activeVariant?.etiqueta ?? route.codigo;

    final fares = route.tarifas.entries;

    return Scaffold(
      backgroundColor: BajaColors.negroCarbon,
      body: Column(
        children: [
          // 1. Mitad superior (36%): Mapa oscuro con el trazo activo
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.36,
            child: Stack(
              children: [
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
                    MarkerLayer(markers: markers),
                  ],
                ),
                // Controles circulares flotantes superiores
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: BajaSpacing.pageMargin,
                      vertical: BajaSpacing.md,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        BajaCircleIconButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Volver',
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                        BajaCircleIconButton(
                          icon: isFav
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          iconColor: isFav
                              ? BajaColors.fucsiaChicha
                              : BajaColors.blanco,
                          tooltip: isFav
                              ? 'Quitar de favoritos'
                              : 'Guardar en favoritos',
                          onPressed: () {
                            ref
                                .read(favoriteRouteIdsProvider.notifier)
                                .toggle(route.id);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. Mitad inferior (64%): Bottom sheet carbón mate #121318
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -20),
              child: Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: BajaColors.negroCarbon,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(BajaRadius.sheet),
                  ),
                  border: Border(
                    top: BorderSide(color: BajaColors.bordeSutil),
                  ),
                ),
                child: Column(
                  children: [
                    // Tirador
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 6),
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: BajaColors.blanco.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(BajaRadius.full),
                        ),
                      ),
                    ),

                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          BajaSpacing.pageMargin,
                          BajaSpacing.xs,
                          BajaSpacing.pageMargin,
                          BajaSpacing.lg,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Cabecera: Línea + Empresa + Badge amarillo Cada X min
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        route.codigo,
                                        style: BajaTextStyles.headlineLg,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        route.empresa,
                                        style: BajaTextStyles.bodyMd.copyWith(
                                          color: BajaColors.grisPlata,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: BajaSpacing.md),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: BajaColors.amarilloSol,
                                    borderRadius: BorderRadius.circular(
                                      BajaRadius.full,
                                    ),
                                  ),
                                  child: Text(
                                    'Cada ${route.frecuenciaMin} min',
                                    style: BajaTextStyles.labelSm.copyWith(
                                      color: BajaColors.negroCarbon,
                                      fontFeatures:
                                          BajaTextStyles.tabularFeatures,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Resumen real de subida y bajada si viene del Planificador
                            if (showingTripSegment) ...[
                              const SizedBox(height: BajaSpacing.md),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: BajaColors.grafito,
                                  borderRadius:
                                      BorderRadius.circular(BajaRadius.lg),
                                  border: Border.all(
                                    color: BajaColors.cianElectrico
                                        .withValues(alpha: 0.35),
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Subes a ${trip.walkToBoardingMeters.round()} m · Bajas a ${trip.walkFromAlightingMeters.round()} m',
                                            style: BajaTextStyles.labelLg
                                                .copyWith(
                                              fontFeatures: BajaTextStyles
                                                  .tabularFeatures,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'En combi: ${(trip.rideDistanceMeters / 1000).toStringAsFixed(1)} km (~${trip.estimatedRideMinutes} min) · Total ~${trip.estimatedTotalMinutes} min',
                                            style: BajaTextStyles.bodySm
                                                .copyWith(
                                              fontFeatures: BajaTextStyles
                                                  .tabularFeatures,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: BajaSpacing.md),

                            // Letrero de parabrisas LED
                            BajaLedBanner(text: ledText),

                            const SizedBox(height: BajaSpacing.md),

                            // Identificador visual de la combi
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: BajaColors.grafito,
                                borderRadius:
                                    BorderRadius.circular(BajaRadius.lg),
                                border:
                                    Border.all(color: BajaColors.bordeSutil),
                              ),
                              child: Row(
                                children: [
                                  BajaCombiIllustration(
                                    stripeColor: routeAccentColor(route),
                                    secondaryStripeColor:
                                        _secondaryStripeColor(route),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      route.descripcionVisual,
                                      style: BajaTextStyles.bodyMd,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: BajaSpacing.md),

                            // Tabs horizontales de variantes (Ida / Vuelta / Ramal)
                            if (route.variantes.isNotEmpty)
                              Container(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: BajaColors.bordeSutil,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  children: List.generate(
                                    route.variantes.length,
                                    (index) {
                                      final variant = route.variantes[index];
                                      final selected = index == safeIdx;
                                      return Expanded(
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap: () {
                                            setState(() {
                                              _selectedVariantIndex = index;
                                            });
                                            _fitActiveVariant(geometries);
                                          },
                                          child: AnimatedContainer(
                                            duration: BajaDurations.stateChange,
                                            padding: const EdgeInsets.only(
                                              bottom: 10,
                                              top: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              border: Border(
                                                bottom: BorderSide(
                                                  color: selected
                                                      ? BajaColors.fucsiaChicha
                                                      : Colors.transparent,
                                                  width: 2.5,
                                                ),
                                              ),
                                            ),
                                            child: Text(
                                              variant.tipo.displayLabel,
                                              textAlign: TextAlign.center,
                                              style: BajaTextStyles.labelLg
                                                  .copyWith(
                                                color: selected
                                                    ? BajaColors.blanco
                                                    : BajaColors.grisPlata,
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),

                            if (activeVariant?.notas != null) ...[
                              const SizedBox(height: BajaSpacing.sm),
                              Text(
                                activeVariant!.notas!,
                                style: BajaTextStyles.bodySm.copyWith(
                                  color: BajaColors.grisPlata,
                                ),
                              ),
                            ],

                            const SizedBox(height: BajaSpacing.md),

                            // Grilla completa de tarifas (3 por fila)
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final itemWidth =
                                    (constraints.maxWidth - BajaSpacing.sm * 2) /
                                        3;
                                return Wrap(
                                  spacing: BajaSpacing.sm,
                                  runSpacing: BajaSpacing.sm,
                                  children: fares.map((fare) {
                                    return SizedBox(
                                      width: itemWidth,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 11,
                                          horizontal: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: BajaColors.grafito,
                                          borderRadius: BorderRadius.circular(
                                              BajaRadius.lg),
                                          border: Border.all(
                                            color: BajaColors.bordeSutil,
                                          ),
                                        ),
                                        child: Column(
                                          children: [
                                            Text(
                                              fare.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: BajaTextStyles.bodySm,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'S/ ${fare.amount.toStringAsFixed(2)}',
                                              style: BajaTextStyles.titleMd
                                                  .copyWith(
                                                fontFeatures: BajaTextStyles
                                                    .tabularFeatures,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                );
                              },
                            ),

                            const SizedBox(height: BajaSpacing.md),

                            // Horario aproximado y distancia
                            Center(
                              child: Text(
                                [
                                  'Horario aprox: ${route.horarioAprox}',
                                  if (activeGeom != null)
                                    '${activeGeom.distanceKm} km',
                                ].join(' · '),
                                style: BajaTextStyles.bodySm.copyWith(
                                  fontFeatures: BajaTextStyles.tabularFeatures,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Botón principal CTA al fondo
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          BajaSpacing.pageMargin,
                          BajaSpacing.xs,
                          BajaSpacing.pageMargin,
                          BajaSpacing.sm,
                        ),
                        child: BajaPrimaryButton(
                          label: showingTripSegment
                              ? 'Iniciar viaje en el mapa'
                              : 'Seguir recorrido',
                          onPressed: () {
                            ref.read(selectedRouteIdProvider.notifier).state =
                                route.id;
                            if (showingTripSegment) {
                              ref.read(activeTripProvider.notifier).state = trip;
                              final othersHidden = route.variantes
                                  .where((v) => v.id != trip.variant.id)
                                  .map((v) => v.id)
                                  .toSet();
                              ref
                                  .read(hiddenVariantIdsProvider.notifier)
                                  .state = othersHidden;
                            } else {
                              ref.read(activeTripProvider.notifier).state = null;
                              ref
                                  .read(hiddenVariantIdsProvider.notifier)
                                  .state = {};
                            }
                            ref.read(activeTabIndexProvider.notifier).state = 0;
                            Navigator.of(context)
                                .popUntil((r) => r.isFirst);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
