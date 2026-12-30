import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/baja_theme.dart';
import '../../../data/models/transit_models.dart';
import '../../../shared/widgets/baja_components.dart';
import '../../map/providers/transit_providers.dart';
import '../../route_detail/screens/route_detail_screen.dart';

class RouteCatalogScreen extends ConsumerStatefulWidget {
  const RouteCatalogScreen({super.key});

  @override
  ConsumerState<RouteCatalogScreen> createState() => _RouteCatalogScreenState();
}

class _RouteCatalogScreenState extends ConsumerState<RouteCatalogScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _activeFilter = 'Todas';

  static const _filters = [
    'Todas',
    'Universidades',
    'Centro',
    'Baños del Inca',
    'Aeropuerto',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesFilter(RouteMetadata route, String filter) {
    if (filter == 'Todas') return true;
    final blob = [
      route.codigo,
      route.letreroFrontal ?? '',
      route.notas ?? '',
      ...route.variantes.map((v) => '${v.etiqueta} ${v.notas ?? ''}'),
    ].join(' ').toLowerCase();

    switch (filter) {
      case 'Universidades':
        return blob.contains('unc') ||
            blob.contains('upn') ||
            blob.contains('universidad') ||
            blob.contains('estudiantil');
      case 'Centro':
        return blob.contains('centro') ||
            blob.contains('mercado') ||
            blob.contains('plaza');
      case 'Baños del Inca':
        return blob.contains('baños');
      case 'Aeropuerto':
        return blob.contains('aeropuerto');
      default:
        return true;
    }
  }

  bool _matchesQuery(RouteMetadata route, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    final blob = [
      route.codigo,
      routeShortNumber(route),
      route.empresa,
      route.descripcionVisual,
      route.letreroFrontal ?? '',
      route.notas ?? '',
      ...route.variantes.map((v) => v.etiqueta),
    ].join(' ').toLowerCase();
    return blob.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    final routesAsync = ref.watch(routesProvider);
    final favorites = ref.watch(favoriteRouteIdsProvider);
    final query = _searchController.text.trim();

    return Scaffold(
      backgroundColor: BajaColors.negroCarbon,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            BajaSpacing.pageMargin,
            20,
            BajaSpacing.pageMargin,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Encabezado
              const Text(
                'Líneas de Cajamarca',
                style: BajaTextStyles.headlineLg,
              ),
              const SizedBox(height: BajaSpacing.xs),
              Text(
                'Explora rutas, tarifas y cómo reconocer cada combi',
                style: BajaTextStyles.bodyMd.copyWith(
                  color: BajaColors.grisPlata,
                ),
              ),

              const SizedBox(height: BajaSpacing.lg),

              // 2. Buscador oscuro (#1D1F27)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: BajaColors.grafito,
                  borderRadius: BorderRadius.circular(BajaRadius.card),
                  border: Border.all(color: BajaColors.bordeSutil),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.search_rounded,
                      size: 20,
                      color: BajaColors.grisPlata,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        style: BajaTextStyles.bodyMd,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                          hintText:
                              'Buscar por número, calle o lugar (ej. UNC, Mall...)',
                          hintStyle: BajaTextStyles.bodySm.copyWith(
                            color: BajaColors.grisPlata,
                          ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                    if (query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        child: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: BajaColors.grisPlata,
                        ),
                      ),
                  ],
                ),
              ),

              const SizedBox(height: BajaSpacing.md),

              // 3. Filtros horizontales tipo pills
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: BajaSpacing.sm),
                  itemBuilder: (context, index) {
                    final filter = _filters[index];
                    final active = filter == _activeFilter;
                    return GestureDetector(
                      onTap: () => setState(() => _activeFilter = filter),
                      child: AnimatedContainer(
                        duration: BajaDurations.stateChange,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? BajaColors.fucsiaChicha
                              : BajaColors.grafito,
                          borderRadius: BorderRadius.circular(BajaRadius.full),
                          border: active
                              ? null
                              : Border.all(color: BajaColors.bordeSutil),
                        ),
                        child: Center(
                          child: Text(
                            filter,
                            style: BajaTextStyles.labelSm.copyWith(
                              color: BajaColors.blanco,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: BajaSpacing.lg),

              // 4. Lista vertical de tarjetas grafito
              Expanded(
                child: routesAsync.when(
                  loading: () => const Center(
                    child: CircularProgressIndicator(
                      color: BajaColors.fucsiaChicha,
                    ),
                  ),
                  error: (err, _) => Center(
                    child: Text(
                      'Error cargando líneas: $err',
                      style: BajaTextStyles.bodyMd,
                    ),
                  ),
                  data: (routes) {
                    final filtered = routes
                        .where(
                          (r) =>
                              _matchesFilter(r, _activeFilter) &&
                              _matchesQuery(r, query),
                        )
                        .toList();

                    if (filtered.isEmpty) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 96),
                          child: BajaEmptyState(
                            icon: Icons.directions_bus_outlined,
                            title: 'Sin líneas para ese filtro',
                            subtitle:
                                'Prueba limpiando la búsqueda o selecciona "Todas" para ver las rutas activas.',
                            actionLabel: 'Mostrar todas',
                            onAction: () {
                              _searchController.clear();
                              setState(() => _activeFilter = 'Todas');
                            },
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: const EdgeInsets.only(bottom: 112),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: BajaSpacing.md),
                      itemBuilder: (context, index) {
                        final route = filtered[index];
                        final isFav = favorites.contains(route.id);
                        return _CatalogRouteCard(
                          route: route,
                          isFavorite: isFav,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => RouteDetailScreen(route: route),
                              ),
                            );
                          },
                          onToggleFavorite: () {
                            ref
                                .read(favoriteRouteIdsProvider.notifier)
                                .toggle(route.id);
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogRouteCard extends StatelessWidget {
  const _CatalogRouteCard({
    required this.route,
    required this.isFavorite,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final RouteMetadata route;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final badgeBg = routeAccentColor(route);
    final badgeFg = contrastOnColor(badgeBg);
    final miniSign = (route.letreroFrontal ?? route.empresa)
        .replaceAll(' - ', ' · ')
        .toUpperCase();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(BajaRadius.card),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: BajaColors.grafito,
          borderRadius: BorderRadius.circular(BajaRadius.card),
          border: Border.all(color: BajaColors.bordeSutil),
        ),
        child: Row(
          children: [
            // Bloque cuadrado redondeado con número (01, 14)
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: badgeBg,
                borderRadius: BorderRadius.circular(BajaRadius.md),
              ),
              alignment: Alignment.center,
              child: Text(
                routeShortNumber(route),
                style: BajaTextStyles.headlineMd.copyWith(
                  color: badgeFg,
                  fontFeatures: BajaTextStyles.tabularFeatures,
                ),
              ),
            ),

            const SizedBox(width: 12),

            // Centro: Nombre, mini letrero amarillo y descripción visual
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(route.codigo, style: BajaTextStyles.titleMd),
                  const SizedBox(height: 2),
                  Text(
                    miniSign,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: BajaTextStyles.labelSm.copyWith(
                      color: BajaColors.amarilloSol.withValues(alpha: 0.92),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    route.descripcionVisual,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: BajaTextStyles.bodySm,
                  ),
                ],
              ),
            ),

            const SizedBox(width: 10),

            // Derecha: Corazón unificado fucsia + frecuencia + tarifa
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: onToggleFavorite,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8, left: 8),
                    child: Icon(
                      isFavorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 21,
                      color: isFavorite
                          ? BajaColors.fucsiaChicha
                          : BajaColors.grisPlata,
                    ),
                  ),
                ),
                Text(
                  '${route.frecuenciaMin} min',
                  style: BajaTextStyles.labelSm.copyWith(
                    color: BajaColors.amarilloSol,
                    fontFeatures: BajaTextStyles.tabularFeatures,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'S/ ${route.tarifas.general.toStringAsFixed(2)}',
                  style: BajaTextStyles.bodySm.copyWith(
                    color: BajaColors.blanco,
                    fontFeatures: BajaTextStyles.tabularFeatures,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
