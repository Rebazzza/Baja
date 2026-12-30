import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/geo/route_matcher.dart';
import '../../../core/theme/baja_theme.dart';
import '../../../data/models/transit_models.dart';
import '../../../data/repositories/local_transit_repository.dart';
import '../../../data/services/location_service.dart';
import '../../../data/services/place_search_service.dart';
import '../../../data/services/preferences_service.dart';

export '../../../data/services/preferences_service.dart'
    show BajaMapStyle, SavedPlace;

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider debe ser sobreescrito en ProviderScope',
  );
});

final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  return PreferencesService(ref.watch(sharedPreferencesProvider));
});

final transitRepositoryProvider = Provider<LocalTransitRepository>(
  (ref) => LocalTransitRepository(),
);

final locationServiceProvider = Provider<LocationService>(
  (ref) => LocationService(),
);

final placeSearchServiceProvider = Provider<PlaceSearchService>(
  (ref) => PlaceSearchService(),
);

class UserLocationNotifier extends AsyncNotifier<UserLocationState> {
  @override
  Future<UserLocationState> build() async {
    return ref.read(locationServiceProvider).getCurrentLocation();
  }

  Future<UserLocationState> refresh() async {
    state = const AsyncLoading();
    final next = await ref.read(locationServiceProvider).getCurrentLocation();
    state = AsyncData(next);
    return next;
  }
}

final userLocationProvider =
    AsyncNotifierProvider<UserLocationNotifier, UserLocationState>(
  UserLocationNotifier.new,
);

class FavoriteRoutesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    return ref.watch(preferencesServiceProvider).loadFavoriteRouteIds();
  }

  void toggle(String routeId) {
    final next = Set<String>.from(state);
    if (next.contains(routeId)) {
      next.remove(routeId);
    } else {
      next.add(routeId);
    }
    state = next;
    ref.read(preferencesServiceProvider).saveFavoriteRouteIds(next);
  }

  void remove(String routeId) {
    if (!state.contains(routeId)) return;
    final next = Set<String>.from(state)..remove(routeId);
    state = next;
    ref.read(preferencesServiceProvider).saveFavoriteRouteIds(next);
  }
}

final favoriteRouteIdsProvider =
    NotifierProvider<FavoriteRoutesNotifier, Set<String>>(
  FavoriteRoutesNotifier.new,
);

class SavedPlacesNotifier extends Notifier<List<SavedPlace>> {
  @override
  List<SavedPlace> build() {
    return ref.watch(preferencesServiceProvider).loadSavedPlaces();
  }

  void addLandmark(Landmark lm, IconData icon) {
    if (state.any((p) => p.landmarkId == lm.id)) return;
    final shortLabel = lm.alias.isNotEmpty ? lm.alias.first : lm.nombre;
    final next = [
      ...state,
      SavedPlace(
        id: lm.id,
        label: shortLabel,
        query: lm.nombre,
        iconCodePoint: icon.codePoint,
        accentColorValue: BajaColors.cianElectrico.toARGB32(),
        landmarkId: lm.id,
      ),
    ];
    state = next;
    ref.read(preferencesServiceProvider).saveSavedPlaces(next);
  }

  void remove(String id) {
    final next = state.where((p) => p.id != id).toList();
    state = next;
    ref.read(preferencesServiceProvider).saveSavedPlaces(next);
  }
}

final savedPlacesProvider =
    NotifierProvider<SavedPlacesNotifier, List<SavedPlace>>(
  SavedPlacesNotifier.new,
);

class MapStyleNotifier extends Notifier<BajaMapStyle> {
  @override
  BajaMapStyle build() {
    return ref.watch(preferencesServiceProvider).loadMapStyle();
  }

  void toggle() {
    final next =
        state == BajaMapStyle.dark ? BajaMapStyle.light : BajaMapStyle.dark;
    state = next;
    ref.read(preferencesServiceProvider).saveMapStyle(next);
  }
}

final mapStyleProvider = NotifierProvider<MapStyleNotifier, BajaMapStyle>(
  MapStyleNotifier.new,
);

final routesProvider = FutureProvider<List<RouteMetadata>>((ref) async {
  return ref.read(transitRepositoryProvider).loadRoutes();
});

final landmarksProvider = FutureProvider<List<Landmark>>((ref) async {
  return ref.read(transitRepositoryProvider).loadLandmarks();
});

/// Carga y cachea todas las rutas con sus polilíneas GeoJSON para búsqueda
/// espacial instantánea 100% offline.
final allRoutesWithGeometriesProvider =
    FutureProvider<List<RouteWithGeometries>>((ref) async {
  final routes = await ref.watch(routesProvider.future);
  final repo = ref.read(transitRepositoryProvider);

  return Future.wait(
    routes.map((route) async {
      final geoms = await Future.wait(
        route.variantes.map(repo.loadVariantGeometry),
      );
      return RouteWithGeometries(route: route, geometries: geoms);
    }),
  );
});

/// Pestaña activa del dock flotante: 0 = Mapa, 1 = Líneas, 2 = Favoritos
final activeTabIndexProvider = StateProvider<int>((ref) => 0);

final selectedRouteIdProvider = StateProvider<String?>((ref) => null);

final selectedQuickLandmarkIdProvider = StateProvider<String?>((ref) => 'unc');

final showLandmarksProvider = StateProvider<bool>((ref) => true);

final hiddenVariantIdsProvider = StateProvider<Set<String>>((ref) => <String>{});

/// Viaje activo cuando el usuario toca "Iniciar viaje en el mapa" en el detalle.
final activeTripProvider = StateProvider<TripMatch?>((ref) => null);

final selectedRouteProvider = Provider<RouteMetadata?>((ref) {
  final routes = ref.watch(routesProvider).valueOrNull;
  if (routes == null || routes.isEmpty) return null;
  final selectedId = ref.watch(selectedRouteIdProvider);
  if (selectedId == null) return routes.first;
  return routes.firstWhere(
    (r) => r.id == selectedId,
    orElse: () => routes.first,
  );
});

final selectedRouteGeometriesProvider =
    FutureProvider<List<LoadedVariantGeometry>>((ref) async {
  final route = ref.watch(selectedRouteProvider);
  if (route == null) return [];
  final repo = ref.read(transitRepositoryProvider);
  return Future.wait(route.variantes.map(repo.loadVariantGeometry));
});

final routeGeometriesByIdProvider = FutureProvider.family<
    List<LoadedVariantGeometry>, String>((ref, routeId) async {
  final routes = await ref.watch(routesProvider.future);
  final route = routes.where((r) => r.id == routeId).firstOrNull;
  if (route == null) return [];
  final repo = ref.read(transitRepositoryProvider);
  return Future.wait(route.variantes.map(repo.loadVariantGeometry));
});
