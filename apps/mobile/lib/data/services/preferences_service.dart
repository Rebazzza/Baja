import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/baja_theme.dart';

enum BajaMapStyle {
  dark,
  light;

  String get tileUrl {
    switch (this) {
      case BajaMapStyle.dark:
        return 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png';
      case BajaMapStyle.light:
        return 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png';
    }
  }

  Color get backgroundColor {
    switch (this) {
      case BajaMapStyle.dark:
        return BajaColors.mapaFondo;
      case BajaMapStyle.light:
        return const Color(0xFFE8ECEF);
    }
  }
}

class SavedPlace {
  const SavedPlace({
    required this.id,
    required this.label,
    required this.query,
    required this.iconCodePoint,
    required this.accentColorValue,
    this.landmarkId,
  });

  final String id;
  final String label;
  final String query;
  final int iconCodePoint;
  final int accentColorValue;
  final String? landmarkId;

  IconData get icon => _iconFromCodePoint(iconCodePoint);
  Color get accentColor => Color(accentColorValue);

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'query': query,
        'iconCodePoint': iconCodePoint,
        'accentColorValue': accentColorValue,
        'landmarkId': landmarkId,
      };

  factory SavedPlace.fromJson(Map<String, dynamic> json) {
    return SavedPlace(
      id: json['id'] as String,
      label: json['label'] as String,
      query: json['query'] as String,
      iconCodePoint:
          (json['iconCodePoint'] as num?)?.toInt() ?? Icons.place_rounded.codePoint,
      accentColorValue: (json['accentColorValue'] as num?)?.toInt() ??
          BajaColors.cianElectrico.toARGB32(),
      landmarkId: json['landmarkId'] as String?,
    );
  }

  static IconData _iconFromCodePoint(int codePoint) {
    if (codePoint == Icons.home_rounded.codePoint) return Icons.home_rounded;
    if (codePoint == Icons.school_rounded.codePoint) return Icons.school_rounded;
    if (codePoint == Icons.shopping_bag_rounded.codePoint) {
      return Icons.shopping_bag_rounded;
    }
    if (codePoint == Icons.local_hospital_rounded.codePoint) {
      return Icons.local_hospital_rounded;
    }
    if (codePoint == Icons.landscape_rounded.codePoint) {
      return Icons.landscape_rounded;
    }
    if (codePoint == Icons.directions_bus_rounded.codePoint) {
      return Icons.directions_bus_rounded;
    }
    if (codePoint == Icons.account_balance_rounded.codePoint) {
      return Icons.account_balance_rounded;
    }
    return Icons.place_rounded;
  }

  static List<SavedPlace> get defaults => [
        SavedPlace(
          id: 'casa',
          label: 'Casa',
          query: 'Plaza de Armas de Cajamarca',
          iconCodePoint: Icons.home_rounded.codePoint,
          accentColorValue: BajaColors.fucsiaChicha.toARGB32(),
          landmarkId: 'plaza-de-armas',
        ),
        SavedPlace(
          id: 'unc',
          label: 'UNC',
          query: 'Universidad Nacional de Cajamarca',
          iconCodePoint: Icons.school_rounded.codePoint,
          accentColorValue: BajaColors.amarilloSol.toARGB32(),
          landmarkId: 'unc',
        ),
      ];
}

class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static const _kOnboardingSeen = 'baja_onboarding_seen_v1';
  static const _kFavoriteRoutes = 'baja_favorite_routes_v1';
  static const _kSavedPlaces = 'baja_saved_places_v1';
  static const _kMapStyle = 'baja_map_style_v1';

  bool get hasSeenOnboarding => _prefs.getBool(_kOnboardingSeen) ?? false;

  Future<void> markOnboardingSeen() async {
    await _prefs.setBool(_kOnboardingSeen, true);
  }

  Set<String> loadFavoriteRouteIds() {
    final stored = _prefs.getStringList(_kFavoriteRoutes);
    if (stored == null) return {'linea-01', 'linea-14'};
    return stored.toSet();
  }

  Future<void> saveFavoriteRouteIds(Set<String> ids) async {
    await _prefs.setStringList(_kFavoriteRoutes, ids.toList());
  }

  List<SavedPlace> loadSavedPlaces() {
    final raw = _prefs.getString(_kSavedPlaces);
    if (raw == null) return SavedPlace.defaults;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((e) => SavedPlace.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return SavedPlace.defaults;
    }
  }

  Future<void> saveSavedPlaces(List<SavedPlace> places) async {
    final encoded = jsonEncode(places.map((p) => p.toJson()).toList());
    await _prefs.setString(_kSavedPlaces, encoded);
  }

  BajaMapStyle loadMapStyle() {
    final raw = _prefs.getString(_kMapStyle);
    return raw == 'light' ? BajaMapStyle.light : BajaMapStyle.dark;
  }

  Future<void> saveMapStyle(BajaMapStyle style) async {
    await _prefs.setString(_kMapStyle, style.name);
  }
}
