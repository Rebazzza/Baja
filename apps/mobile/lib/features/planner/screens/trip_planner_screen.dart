import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/geo/route_matcher.dart';
import '../../../core/theme/baja_theme.dart';
import '../../../data/models/transit_models.dart';
import '../../../data/services/location_service.dart';
import '../../../data/services/place_search_service.dart';
import '../../../shared/widgets/baja_components.dart';
import '../../map/providers/transit_providers.dart';
import '../../route_detail/screens/route_detail_screen.dart';

enum _ActiveSearchField { origin, destination }

class TripPlannerScreen extends ConsumerStatefulWidget {
  const TripPlannerScreen({
    super.key,
    this.initialDestination,
    this.initialDestinationPlace,
  });

  final String? initialDestination;
  final PlaceOption? initialDestinationPlace;

  @override
  ConsumerState<TripPlannerScreen> createState() => _TripPlannerScreenState();
}

class _TripPlannerScreenState extends ConsumerState<TripPlannerScreen> {
  late final TextEditingController _originController;
  late final TextEditingController _destController;
  final FocusNode _originFocus = FocusNode();
  final FocusNode _destFocus = FocusNode();

  PlaceOption? _originPlace;
  PlaceOption? _destPlace;
  bool _initializedDefaults = false;

  _ActiveSearchField? _activeField;
  List<PlaceOption> _localSuggestions = const [];
  List<PlaceOption> _streetSuggestions = const [];
  bool _searchingStreets = false;
  Timer? _debounce;
  int _searchRequestId = 0;

  @override
  void initState() {
    super.initState();
    _originController = TextEditingController();
    _destController = TextEditingController();

    _originFocus.addListener(() {
      if (_originFocus.hasFocus) {
        setState(() => _activeField = _ActiveSearchField.origin);
        _runAutocomplete(_originController.text);
      }
    });
    _destFocus.addListener(() {
      if (_destFocus.hasFocus) {
        setState(() => _activeField = _ActiveSearchField.destination);
        _runAutocomplete(_destController.text);
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _originController.dispose();
    _destController.dispose();
    _originFocus.dispose();
    _destFocus.dispose();
    super.dispose();
  }

  void _ensureInitialized(
    UserLocationState userLoc,
    List<Landmark> landmarks,
  ) {
    if (_initializedDefaults) return;
    _initializedDefaults = true;

    _originPlace = PlaceOption(
      id: 'gps-origin',
      title: userLoc.label,
      position: userLoc.position,
      source: PlaceSource.gps,
    );
    _originController.text = userLoc.label;

    if (widget.initialDestinationPlace != null) {
      _destPlace = widget.initialDestinationPlace;
      _destController.text = widget.initialDestinationPlace!.title;
    } else if (widget.initialDestination != null &&
        widget.initialDestination!.trim().isNotEmpty) {
      final matches = ref
          .read(placeSearchServiceProvider)
          .searchLocalLandmarks(widget.initialDestination!, landmarks);
      if (matches.isNotEmpty) {
        _destPlace = matches.first;
        _destController.text = matches.first.title;
      } else {
        _destController.text = widget.initialDestination!;
      }
    } else if (landmarks.isNotEmpty) {
      final unc = landmarks.where((l) => l.id == 'unc').firstOrNull ?? landmarks.first;
      _destPlace = PlaceOption.fromLandmark(unc);
      _destController.text = unc.nombre;
    }
  }

  void _runAutocomplete(String query) {
    final landmarks = ref.read(landmarksProvider).valueOrNull ?? [];
    final searchService = ref.read(placeSearchServiceProvider);

    setState(() {
      _localSuggestions = searchService.searchLocalLandmarks(query, landmarks);
      if (query.trim().length < 3) {
        _streetSuggestions = const [];
        _searchingStreets = false;
      }
    });

    _debounce?.cancel();
    if (query.trim().length < 3) return;

    final reqId = ++_searchRequestId;
    setState(() => _searchingStreets = true);

    _debounce = Timer(const Duration(milliseconds: 350), () async {
      final streets = await searchService.searchPhotonStreets(query);
      if (!mounted || reqId != _searchRequestId) return;
      setState(() {
        _streetSuggestions = streets;
        _searchingStreets = false;
      });
    });
  }

  void _selectSuggestion(PlaceOption option) {
    _debounce?.cancel();
    setState(() {
      if (_activeField == _ActiveSearchField.origin) {
        _originPlace = option;
        _originController.text = option.title;
      } else {
        _destPlace = option;
        _destController.text = option.title;
      }
      _activeField = null;
      _streetSuggestions = const [];
      _searchingStreets = false;
    });
    FocusScope.of(context).unfocus();
  }

  Future<void> _useCurrentGpsForOrigin() async {
    final loc = await ref.read(userLocationProvider.notifier).refresh();
    if (!mounted) return;
    _selectSuggestion(
      PlaceOption(
        id: 'gps-origin',
        title: loc.label,
        position: loc.position,
        source: PlaceSource.gps,
      ),
    );
  }

  void _swapFields() {
    setState(() {
      final tempPlace = _originPlace;
      final tempText = _originController.text;
      _originPlace = _destPlace;
      _originController.text = _destController.text;
      _destPlace = tempPlace;
      _destController.text = tempText;
      _activeField = null;
    });
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final landmarks = ref.watch(landmarksProvider).valueOrNull ?? [];
    final userLoc =
        ref.watch(userLocationProvider).valueOrNull ?? UserLocationState.fallback;
    final allRoutesAsync = ref.watch(allRoutesWithGeometriesProvider);

    _ensureInitialized(userLoc, landmarks);

    final allRoutes = allRoutesAsync.valueOrNull ?? [];
    final List<TripMatch> matches =
        (_originPlace != null && _destPlace != null && allRoutes.isNotEmpty)
            ? findDirectMatches(
                origin: _originPlace!.position,
                destination: _destPlace!.position,
                originLabel: _originPlace!.title,
                destinationLabel: _destPlace!.title,
                allRoutes: allRoutes,
              )
            : const [];

    final showSuggestions = _activeField != null;

    return Scaffold(
      backgroundColor: BajaColors.negroCarbon,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            BajaSpacing.pageMargin,
            BajaSpacing.md,
            BajaSpacing.pageMargin,
            BajaSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Cabecera oscura
              Row(
                children: [
                  BajaCircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    size: 40,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: BajaSpacing.md),
                  const Text(
                    'Planifica tu viaje',
                    style: BajaTextStyles.headlineMd,
                  ),
                ],
              ),

              const SizedBox(height: BajaSpacing.lg),

              // 2. Bloque Origen y Destino
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: BajaColors.grafito,
                  borderRadius: BorderRadius.circular(BajaRadius.card),
                  border: Border.all(color: BajaColors.bordeSutil),
                ),
                child: Row(
                  children: [
                    // Indicadores cian -> punteado -> fucsia
                    SizedBox(
                      width: 18,
                      height: 70,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: BajaColors.cianElectrico,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: BajaColors.cianElectrico
                                      .withValues(alpha: 0.35),
                                  blurRadius: 6,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: CustomPaint(
                              painter: _DashedLinePainter(),
                            ),
                          ),
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: BajaColors.fucsiaChicha,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: BajaColors.fucsiaChicha
                                      .withValues(alpha: 0.35),
                                  blurRadius: 6,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: BajaSpacing.md),

                    // Campos de texto
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _originController,
                                  focusNode: _originFocus,
                                  style: BajaTextStyles.bodyMd,
                                  onChanged: (v) {
                                    setState(() {
                                      _activeField = _ActiveSearchField.origin;
                                    });
                                    _runAutocomplete(v);
                                  },
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding:
                                        const EdgeInsets.only(bottom: 10),
                                    hintText: 'Origen (ej. Plaza de Armas)',
                                    hintStyle: BajaTextStyles.bodyMd.copyWith(
                                      color: BajaColors.grisPlata,
                                    ),
                                    border: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                          color: BajaColors.bordeSutil),
                                    ),
                                    enabledBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                          color: BajaColors.bordeSutil),
                                    ),
                                    focusedBorder: const UnderlineInputBorder(
                                      borderSide: BorderSide(
                                        color: BajaColors.cianElectrico,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              if (_originController.text.isNotEmpty)
                                GestureDetector(
                                  onTap: () {
                                    _originController.clear();
                                    setState(() {
                                      _originPlace = null;
                                      _activeField = _ActiveSearchField.origin;
                                    });
                                    _originFocus.requestFocus();
                                    _runAutocomplete('');
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.only(
                                        left: 4, bottom: 8, right: 2),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 16,
                                      color: BajaColors.grisPlata,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _destController,
                                  focusNode: _destFocus,
                                  style: BajaTextStyles.bodyMd,
                                  onChanged: (v) {
                                    setState(() {
                                      _activeField =
                                          _ActiveSearchField.destination;
                                    });
                                    _runAutocomplete(v);
                                  },
                                  decoration: InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.zero,
                                    hintText: '¿A dónde vas? (lugar o jirón)',
                                    hintStyle: BajaTextStyles.bodyMd.copyWith(
                                      color: BajaColors.grisPlata,
                                    ),
                                    border: InputBorder.none,
                                  ),
                                ),
                              ),
                              if (_destController.text.isNotEmpty)
                                GestureDetector(
                                  onTap: () {
                                    _destController.clear();
                                    setState(() {
                                      _destPlace = null;
                                      _activeField =
                                          _ActiveSearchField.destination;
                                    });
                                    _destFocus.requestFocus();
                                    _runAutocomplete('');
                                  },
                                  child: const Padding(
                                    padding: EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: BajaColors.grisPlata,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: BajaSpacing.sm),

                    // Botón invertir
                    GestureDetector(
                      onTap: _swapFields,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: BajaColors.negroCarbon,
                          shape: BoxShape.circle,
                          border: Border.all(color: BajaColors.bordeSutil),
                        ),
                        child: const Icon(
                          Icons.swap_vert_rounded,
                          size: 18,
                          color: BajaColors.grisPlata,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: BajaSpacing.md),

              // 3. Chips horizontales de lugares populares
              SizedBox(
                height: 38,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: landmarks.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: BajaSpacing.sm),
                  itemBuilder: (context, index) {
                    final lm = landmarks[index];
                    final label =
                        lm.alias.isNotEmpty ? lm.alias.first : lm.nombre;
                    final isSelected = _destPlace?.landmarkId == lm.id;
                    return GestureDetector(
                      onTap: () {
                        final opt = PlaceOption.fromLandmark(lm);
                        setState(() {
                          _destPlace = opt;
                          _destController.text = opt.title;
                          _activeField = null;
                        });
                        FocusScope.of(context).unfocus();
                      },
                      child: AnimatedContainer(
                        duration: BajaDurations.stateChange,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? BajaColors.fucsiaChicha
                              : BajaColors.grafito,
                          borderRadius: BorderRadius.circular(BajaRadius.full),
                          border: isSelected
                              ? null
                              : Border.all(color: BajaColors.bordeSutil),
                        ),
                        child: Center(
                          child: Text(label, style: BajaTextStyles.labelSm),
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: BajaSpacing.lg),

              // 4. Lista de sugerencias (si está editando) o Rutas recomendadas
              if (showSuggestions)
                Expanded(
                  child: _AutocompleteList(
                    isOriginField: _activeField == _ActiveSearchField.origin,
                    localSuggestions: _localSuggestions,
                    streetSuggestions: _streetSuggestions,
                    searchingStreets: _searchingStreets,
                    onUseGps: _useCurrentGpsForOrigin,
                    onSelect: _selectSuggestion,
                  ),
                )
              else ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Rutas recomendadas',
                      style: BajaTextStyles.titleMd,
                    ),
                    Text(
                      '${matches.length} ${matches.length == 1 ? 'opción' : 'opciones'}',
                      style: BajaTextStyles.bodySm.copyWith(
                        fontFeatures: BajaTextStyles.tabularFeatures,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: BajaSpacing.md),

                Expanded(
                  child: allRoutesAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: BajaColors.fucsiaChicha,
                      ),
                    ),
                    error: (err, _) => Center(
                      child: Text(
                        'Error cargando trazados: $err',
                        style: BajaTextStyles.bodyMd,
                      ),
                    ),
                    data: (_) {
                      if (_originPlace == null || _destPlace == null) {
                        return const Center(
                          child: BajaEmptyState(
                            icon: Icons.place_outlined,
                            title: 'Elige tu origen y destino',
                            subtitle:
                                'Escribe un punto de referencia o un jirón de Cajamarca para calcular qué combi tomar.',
                          ),
                        );
                      }

                      if (matches.isEmpty) {
                        return Center(
                          child: BajaEmptyState(
                            icon: Icons.directions_bus_outlined,
                            title: 'Sin ruta directa para ese tramo',
                            subtitle:
                                'Ninguna línea cargada pasa a menos de 450 m de ambos puntos en ese sentido. Prueba invertir el viaje o elegir otro punto cercano.',
                            actionLabel: 'Invertir origen y destino',
                            onAction: _swapFields,
                          ),
                        );
                      }

                      return ListView.separated(
                        itemCount: matches.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: BajaSpacing.md),
                        itemBuilder: (context, index) {
                          final match = matches[index];
                          return _RecommendedRouteCard(
                            match: match,
                            isTopPick: index == 0,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => RouteDetailScreen(
                                    route: match.route,
                                    tripMatch: match,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AutocompleteList extends StatelessWidget {
  const _AutocompleteList({
    required this.isOriginField,
    required this.localSuggestions,
    required this.streetSuggestions,
    required this.searchingStreets,
    required this.onUseGps,
    required this.onSelect,
  });

  final bool isOriginField;
  final List<PlaceOption> localSuggestions;
  final List<PlaceOption> streetSuggestions;
  final bool searchingStreets;
  final VoidCallback onUseGps;
  final ValueChanged<PlaceOption> onSelect;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        if (isOriginField) ...[
          InkWell(
            onTap: onUseGps,
            borderRadius: BorderRadius.circular(BajaRadius.lg),
            child: Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: BajaSpacing.sm),
              decoration: BoxDecoration(
                color: BajaColors.grafito,
                borderRadius: BorderRadius.circular(BajaRadius.lg),
                border: Border.all(
                  color: BajaColors.cianElectrico.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.my_location_rounded,
                    color: BajaColors.amarilloSol,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Usar mi ubicación GPS',
                          style: BajaTextStyles.labelLg,
                        ),
                        Text(
                          'Detecta tu posición actual en Cajamarca',
                          style: BajaTextStyles.bodySm,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],

        if (localSuggestions.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 4),
            child: Text(
              'Puntos de referencia',
              style: BajaTextStyles.labelSm.copyWith(
                color: BajaColors.grisPlata,
              ),
            ),
          ),
          ...localSuggestions.map(
            (opt) => _SuggestionTile(
              option: opt,
              onTap: () => onSelect(opt),
            ),
          ),
        ],

        if (searchingStreets || streetSuggestions.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8, top: 12),
            child: Row(
              children: [
                Text(
                  'Calles y direcciones (OSM)',
                  style: BajaTextStyles.labelSm.copyWith(
                    color: BajaColors.grisPlata,
                  ),
                ),
                if (searchingStreets) ...[
                  const SizedBox(width: 8),
                  const SizedBox(
                    width: 12,
                    height: 12,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: BajaColors.cianElectrico,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ...streetSuggestions.map(
            (opt) => _SuggestionTile(
              option: opt,
              onTap: () => onSelect(opt),
            ),
          ),
        ],

        if (!searchingStreets &&
            localSuggestions.isEmpty &&
            streetSuggestions.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: BajaEmptyState(
              icon: Icons.search_off_rounded,
              title: 'Sin resultados en Cajamarca',
              subtitle:
                  'Prueba con un punto conocido (UNC, UPN, Real Plaza, Baños) o el nombre de un jirón.',
            ),
          ),
      ],
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.option,
    required this.onTap,
  });

  final PlaceOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isStreet = option.source == PlaceSource.street;
    return Padding(
      padding: const EdgeInsets.only(bottom: BajaSpacing.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(BajaRadius.lg),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: BajaColors.grafito,
            borderRadius: BorderRadius.circular(BajaRadius.lg),
            border: Border.all(color: BajaColors.bordeSutil),
          ),
          child: Row(
            children: [
              Icon(
                isStreet
                    ? Icons.signpost_outlined
                    : landmarkCategoryIcon(option.category ?? ''),
                size: 20,
                color: isStreet
                    ? BajaColors.cianElectrico
                    : BajaColors.amarilloSol,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: BajaTextStyles.labelLg,
                    ),
                    if (option.subtitle != null &&
                        option.subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        option.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: BajaTextStyles.bodySm,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecommendedRouteCard extends StatelessWidget {
  const _RecommendedRouteCard({
    required this.match,
    required this.isTopPick,
    required this.onTap,
  });

  final TripMatch match;
  final bool isTopPick;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final route = match.route;
    final accent = routeAccentColor(route);
    final totalWalkM = match.totalWalkMeters.round();
    final walkLabel = match.estimatedWalkMinutes == 0
        ? '${route.codigo} · Directo (${totalWalkM}m)'
        : '${route.codigo} · Camina ${match.estimatedWalkMinutes} min (${totalWalkM}m)';

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(BajaRadius.card),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: BajaColors.grafito,
          borderRadius: BorderRadius.circular(BajaRadius.card),
          border: Border.all(
            color: isTopPick
                ? BajaColors.fucsiaChicha.withValues(alpha: 0.65)
                : BajaColors.bordeSutil,
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 6,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(BajaRadius.full),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            walkLabel,
                            style: BajaTextStyles.titleMd.copyWith(
                              fontFeatures: BajaTextStyles.tabularFeatures,
                            ),
                          ),
                        ),
                        if (isTopPick)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: BajaColors.amarilloSol,
                              borderRadius:
                                  BorderRadius.circular(BajaRadius.full),
                            ),
                            child: Text(
                              'Más rápida',
                              style: BajaTextStyles.labelSm.copyWith(
                                color: BajaColors.negroCarbon,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (route.letreroFrontal != null)
                      BajaLedBanner(
                        text: route.letreroFrontal!,
                        compact: true,
                      ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '~${match.estimatedTotalMinutes} min · ${match.variant.tipo.displayLabel} · Cada ${route.frecuenciaMin} min',
                          style: BajaTextStyles.bodyMd.copyWith(
                            fontFeatures: BajaTextStyles.tabularFeatures,
                          ),
                        ),
                        Text(
                          'S/ ${route.tarifas.general.toStringAsFixed(2)}',
                          style: BajaTextStyles.titleMd.copyWith(
                            fontFeatures: BajaTextStyles.tabularFeatures,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Subes a ${match.walkToBoardingMeters.round()} m · Bajas a ${match.walkFromAlightingMeters.round()} m de tu destino',
                      style: BajaTextStyles.bodySm.copyWith(
                        fontFeatures: BajaTextStyles.tabularFeatures,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashedLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = BajaColors.grisPlata.withValues(alpha: 0.45)
      ..strokeWidth = 1.6;
    const dash = 4.0;
    const gap = 3.5;
    double y = 4;
    while (y < size.height - 4) {
      canvas.drawLine(
        Offset(size.width / 2, y),
        Offset(size.width / 2, (y + dash).clamp(0, size.height - 4)),
        paint,
      );
      y += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
