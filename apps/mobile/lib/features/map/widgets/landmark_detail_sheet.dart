import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/geo/route_matcher.dart';
import '../../../core/theme/baja_theme.dart';
import '../../../data/models/transit_models.dart';
import '../../../data/services/place_search_service.dart';
import '../../../shared/widgets/baja_components.dart';
import '../../planner/screens/trip_planner_screen.dart';
import '../../route_detail/screens/route_detail_screen.dart';
import '../providers/transit_providers.dart';

/// Vista de Punto de Referencia (Landmark) con cruce espacial real sobre GeoJSON.
class LandmarkDetailScreen extends ConsumerWidget {
  const LandmarkDetailScreen({
    super.key,
    required this.landmark,
  });

  final Landmark landmark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allRoutesAsync = ref.watch(allRoutesWithGeometriesProvider);
    final mapStyle = ref.watch(mapStyleProvider);
    final allRoutes = allRoutesAsync.valueOrNull ?? [];
    final nearbyMatches = findRoutesNearPoint(
      point: landmark.posicion,
      allRoutes: allRoutes,
      maxDistanceMeters: 350,
    );
    final shortChip =
        landmark.alias.isNotEmpty ? landmark.alias.first : landmark.nombre;

    return Scaffold(
      backgroundColor: BajaColors.negroCarbon,
      body: Column(
        children: [
          // 1. Parte superior (48%): Mapa centrado en el pin destacado amarillo
          SizedBox(
            height: MediaQuery.sizeOf(context).height * 0.48,
            child: Stack(
              children: [
                FlutterMap(
                  options: MapOptions(
                    initialCenter: landmark.posicion,
                    initialZoom: 15.5,
                    minZoom: 12,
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
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: landmark.posicion,
                          width: 110,
                          height: 92,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: BajaColors.amarilloSol,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: BajaColors.negroCarbon,
                                    width: 2.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: BajaColors.amarilloSol
                                          .withValues(alpha: 0.45),
                                      blurRadius: 18,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  landmarkCategoryIcon(landmark.categoria),
                                  color: BajaColors.negroCarbon,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: BajaColors.negroCarbon
                                      .withValues(alpha: 0.95),
                                  borderRadius:
                                      BorderRadius.circular(BajaRadius.full),
                                  border: Border.all(
                                    color: BajaColors.amarilloSol
                                        .withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Text(
                                  shortChip,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: BajaTextStyles.labelSm.copyWith(
                                    color: BajaColors.amarilloSol,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Botón circular volver
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(BajaSpacing.pageMargin),
                    child: BajaCircleIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: 'Volver al mapa',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. Parte inferior (52%): Bottom sheet compacto en negro carbón
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -22),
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
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 8),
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
                          BajaSpacing.md,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Pill categoría
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: BajaColors.amarilloSol
                                    .withValues(alpha: 0.15),
                                borderRadius:
                                    BorderRadius.circular(BajaRadius.full),
                                border: Border.all(
                                  color: BajaColors.amarilloSol
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Text(
                                landmarkCategoryLabel(landmark.categoria),
                                style: BajaTextStyles.labelSm.copyWith(
                                  color: BajaColors.amarilloSol,
                                ),
                              ),
                            ),

                            const SizedBox(height: BajaSpacing.sm),

                            Text(
                              landmark.nombre,
                              style: BajaTextStyles.headlineMd,
                            ),
                            if (landmark.referencia != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                landmark.referencia!,
                                style: BajaTextStyles.bodySm,
                              ),
                            ],

                            const SizedBox(height: BajaSpacing.lg),

                            Text(
                              'Combis que pasan por aquí (${nearbyMatches.length}):',
                              style: BajaTextStyles.labelLg.copyWith(
                                color: BajaColors.grisPlata,
                              ),
                            ),

                            const SizedBox(height: BajaSpacing.sm),

                            if (allRoutesAsync.isLoading)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: BajaColors.fucsiaChicha,
                                  ),
                                ),
                              )
                            else if (nearbyMatches.isEmpty)
                              const BajaEmptyState(
                                icon: Icons.directions_bus_outlined,
                                title: 'Sin combis registradas cerca',
                                subtitle:
                                    'Ninguna línea cargada pasa a menos de 350 m de este punto todavía.',
                              )
                            else
                              ...nearbyMatches.map((match) {
                                final route = match.route;
                                final accent = routeAccentColor(route);
                                final distMeters = match.distanceMeters.round();
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: BajaSpacing.sm,
                                  ),
                                  child: InkWell(
                                    onTap: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              RouteDetailScreen(route: route),
                                        ),
                                      );
                                    },
                                    borderRadius:
                                        BorderRadius.circular(BajaRadius.card),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: BajaColors.grafito,
                                        borderRadius: BorderRadius.circular(
                                          BajaRadius.card,
                                        ),
                                        border: Border.all(
                                          color: BajaColors.bordeSutil,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 6,
                                            height: 28,
                                            decoration: BoxDecoration(
                                              color: accent,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                BajaRadius.full,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${route.codigo} · Cada ${route.frecuenciaMin} min · S/ ${route.tarifas.general.toStringAsFixed(2)}',
                                                  style: BajaTextStyles.labelLg
                                                      .copyWith(
                                                    fontFeatures: BajaTextStyles
                                                        .tabularFeatures,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Pasa a $distMeters m (${match.variant.tipo.displayLabel})',
                                                  style: BajaTextStyles.bodySm
                                                      .copyWith(
                                                    fontFeatures: BajaTextStyles
                                                        .tabularFeatures,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const Icon(
                                            Icons.chevron_right_rounded,
                                            color: BajaColors.grisPlata,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
                      ),
                    ),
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
                          label: '¿Cómo llegar aquí?',
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => TripPlannerScreen(
                                  initialDestinationPlace:
                                      PlaceOption.fromLandmark(landmark),
                                ),
                              ),
                            );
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
