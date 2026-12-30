import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/baja_theme.dart';
import '../../../data/models/transit_models.dart';
import '../../../shared/widgets/baja_components.dart';
import '../../map/providers/transit_providers.dart';
import '../../planner/screens/trip_planner_screen.dart';
import '../../route_detail/screens/route_detail_screen.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  void _showAddPlaceSheet(
    BuildContext context,
    WidgetRef ref,
    List<Landmark> landmarks,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: BajaColors.negroCarbon,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(BajaRadius.sheet),
        ),
      ),
      builder: (sheetCtx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              BajaSpacing.pageMargin,
              12,
              BajaSpacing.pageMargin,
              20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: BajaColors.blanco.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(BajaRadius.full),
                    ),
                  ),
                ),
                const Text(
                  'Agregar lugar rápido',
                  style: BajaTextStyles.headlineMd,
                ),
                const SizedBox(height: 4),
                Text(
                  'Elige un punto de referencia de Cajamarca para acceder en 1 toque',
                  style: BajaTextStyles.bodySm,
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: landmarks.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: BajaSpacing.sm),
                    itemBuilder: (_, index) {
                      final lm = landmarks[index];
                      return InkWell(
                        onTap: () {
                          ref
                              .read(savedPlacesProvider.notifier)
                              .addLandmark(lm, landmarkCategoryIcon(lm.categoria));
                          Navigator.of(sheetCtx).pop();
                        },
                        borderRadius: BorderRadius.circular(BajaRadius.lg),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: BajaColors.grafito,
                            borderRadius: BorderRadius.circular(BajaRadius.lg),
                            border: Border.all(color: BajaColors.bordeSutil),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                landmarkCategoryIcon(lm.categoria),
                                color: BajaColors.amarilloSol,
                                size: 20,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(lm.nombre,
                                        style: BajaTextStyles.labelLg),
                                    if (lm.referencia != null)
                                      Text(lm.referencia!,
                                          style: BajaTextStyles.bodySm),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.add_circle_outline_rounded,
                                color: BajaColors.fucsiaChicha,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routes = ref.watch(routesProvider).valueOrNull ?? [];
    final landmarks = ref.watch(landmarksProvider).valueOrNull ?? [];
    final favoriteIds = ref.watch(favoriteRouteIdsProvider);
    final savedPlaces = ref.watch(savedPlacesProvider);

    final favoriteRoutes =
        routes.where((r) => favoriteIds.contains(r.id)).toList();

    return Scaffold(
      backgroundColor: BajaColors.negroCarbon,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            BajaSpacing.pageMargin,
            24,
            BajaSpacing.pageMargin,
            116,
          ),
          children: [
            // 1. Encabezado
            const Text('Tus favoritos', style: BajaTextStyles.headlineLg),
            const SizedBox(height: BajaSpacing.xs),
            Text(
              'Acceso rápido a tus combis y destinos diarios',
              style: BajaTextStyles.bodyMd.copyWith(
                color: BajaColors.grisPlata,
              ),
            ),

            const SizedBox(height: BajaSpacing.lg),

            // 2. Lugares guardados (grilla compacta de 3 columnas)
            Text(
              'Lugares guardados',
              style: BajaTextStyles.labelLg.copyWith(
                color: BajaColors.grisPlata,
              ),
            ),
            const SizedBox(height: BajaSpacing.sm),

            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: BajaSpacing.sm,
              mainAxisSpacing: BajaSpacing.sm,
              childAspectRatio: 1.05,
              children: [
                ...savedPlaces.map(
                  (place) => InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => TripPlannerScreen(
                            initialDestination: place.query,
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(BajaRadius.card),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: BajaColors.grafito,
                        borderRadius: BorderRadius.circular(BajaRadius.card),
                        border: Border.all(color: BajaColors.bordeSutil),
                      ),
                      child: Stack(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color:
                                      place.accentColor.withValues(alpha: 0.16),
                                  borderRadius:
                                      BorderRadius.circular(BajaRadius.md),
                                ),
                                child: Icon(
                                  place.icon,
                                  color: place.accentColor,
                                  size: 20,
                                ),
                              ),
                              Text(
                                place.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: BajaTextStyles.labelLg,
                              ),
                            ],
                          ),
                          Positioned(
                            top: 0,
                            right: 0,
                            child: GestureDetector(
                              onTap: () {
                                ref
                                    .read(savedPlacesProvider.notifier)
                                    .remove(place.id);
                              },
                              behavior: HitTestBehavior.opaque,
                              child: const Padding(
                                padding: EdgeInsets.all(2),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 15,
                                  color: BajaColors.grisPlata,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                // Botón "+ Agregar"
                InkWell(
                  onTap: () => _showAddPlaceSheet(context, ref, landmarks),
                  borderRadius: BorderRadius.circular(BajaRadius.card),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BajaColors.grafito.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(BajaRadius.card),
                      border: Border.all(
                        color: BajaColors.blanco.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: BajaColors.blanco.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(BajaRadius.md),
                          ),
                          child: const Icon(
                            Icons.add_rounded,
                            color: BajaColors.grisPlata,
                            size: 20,
                          ),
                        ),
                        Text(
                          '+ Agregar',
                          style: BajaTextStyles.labelLg.copyWith(
                            color: BajaColors.grisPlata,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: BajaSpacing.xl),

            // 3. Rutas guardadas
            Text(
              'Rutas guardadas',
              style: BajaTextStyles.labelLg.copyWith(
                color: BajaColors.grisPlata,
              ),
            ),
            const SizedBox(height: BajaSpacing.md),

            if (favoriteRoutes.isEmpty)
              BajaEmptyState(
                icon: Icons.favorite_border_rounded,
                title: 'Aún no tienes rutas guardadas',
                subtitle:
                    'Toca el corazón en cualquier línea para tenerla siempre a la mano.',
                actionLabel: 'Explorar líneas',
                onAction: () {
                  ref.read(activeTabIndexProvider.notifier).state = 1;
                },
              )
            else
              ...favoriteRoutes.map((route) {
                final accent = routeAccentColor(route);
                final miniSign = (route.letreroFrontal ?? route.empresa)
                    .replaceAll(' - ', ' · ')
                    .toUpperCase();
                return Padding(
                  padding: const EdgeInsets.only(bottom: BajaSpacing.md),
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => RouteDetailScreen(route: route),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(BajaRadius.card),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: BajaColors.grafito,
                        borderRadius: BorderRadius.circular(BajaRadius.card),
                        border: Border.all(color: BajaColors.bordeSutil),
                      ),
                      child: IntrinsicHeight(
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius:
                                    BorderRadius.circular(BajaRadius.full),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    route.codigo,
                                    style: BajaTextStyles.titleMd,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    miniSign,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: BajaTextStyles.labelSm.copyWith(
                                      color: BajaColors.amarilloSol,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Cada ${route.frecuenciaMin} min · S/ ${route.tarifas.general.toStringAsFixed(2)}',
                                    style: BajaTextStyles.bodySm.copyWith(
                                      fontFeatures:
                                          BajaTextStyles.tabularFeatures,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'Quitar de favoritos',
                              onPressed: () {
                                ref
                                    .read(favoriteRouteIdsProvider.notifier)
                                    .remove(route.id);
                              },
                              icon: const Icon(
                                Icons.favorite_rounded,
                                color: BajaColors.fucsiaChicha,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
