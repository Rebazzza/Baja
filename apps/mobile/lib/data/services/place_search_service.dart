import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/transit_models.dart';

enum PlaceSource { gps, landmark, street }

class PlaceOption {
  const PlaceOption({
    required this.id,
    required this.title,
    required this.position,
    required this.source,
    this.subtitle,
    this.landmarkId,
    this.category,
  });

  final String id;
  final String title;
  final LatLng position;
  final PlaceSource source;
  final String? subtitle;
  final String? landmarkId;
  final String? category;

  factory PlaceOption.fromLandmark(Landmark lm) {
    return PlaceOption(
      id: 'lm-${lm.id}',
      title: lm.nombre,
      subtitle: lm.referencia ??
          (lm.alias.isNotEmpty ? lm.alias.take(3).join(' · ') : null),
      position: lm.posicion,
      source: PlaceSource.landmark,
      landmarkId: lm.id,
      category: lm.categoria,
    );
  }
}

class PlaceSearchService {
  static String _normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('é', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ñ', 'n')
        .trim();
  }

  /// Búsqueda instantánea y offline sobre el diccionario de landmarks locales.
  List<PlaceOption> searchLocalLandmarks(
    String query,
    List<Landmark> landmarks,
  ) {
    final q = _normalize(query);
    if (q.isEmpty) {
      return landmarks.take(6).map(PlaceOption.fromLandmark).toList();
    }

    final scored = <({PlaceOption option, int score})>[];
    for (final lm in landmarks) {
      final nameNorm = _normalize(lm.nombre);
      final refNorm = _normalize(lm.referencia ?? '');
      final aliasesNorm = lm.alias.map(_normalize).toList();

      int score = 0;
      if (aliasesNorm.any((a) => a == q) || nameNorm == q) {
        score = 100;
      } else if (aliasesNorm.any((a) => a.startsWith(q)) ||
          nameNorm.startsWith(q)) {
        score = 70;
      } else if (nameNorm.contains(q) ||
          aliasesNorm.any((a) => a.contains(q)) ||
          refNorm.contains(q)) {
        score = 40;
      }

      if (score > 0) {
        scored.add((option: PlaceOption.fromLandmark(lm), score: score));
      }
    }

    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((e) => e.option).toList();
  }

  /// Geocodificación gratuita con Photon (OpenStreetMap) sesgada a Cajamarca.
  /// Si no hay internet o hay timeout, devuelve lista vacía sin lanzar error.
  Future<List<PlaceOption>> searchPhotonStreets(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 3) return const [];

    try {
      final uri = Uri.https('photon.komoot.io', '/api/', {
        'q': '$trimmed Cajamarca',
        'lat': '-7.1617',
        'lon': '-78.5128',
        'bbox': '-78.68,-7.30,-78.35,-7.02',
        'limit': '5',
      });

      final response = await http
          .get(
            uri,
            headers: const {'User-Agent': 'BajaCajamarcaApp/1.0'},
          )
          .timeout(const Duration(seconds: 4));

      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final features = decoded['features'] as List<dynamic>? ?? [];
      final results = <PlaceOption>[];

      for (int i = 0; i < features.length; i++) {
        final feature = features[i] as Map<String, dynamic>;
        final geom = feature['geometry'] as Map<String, dynamic>?;
        final props = feature['properties'] as Map<String, dynamic>? ?? {};
        final coords = geom?['coordinates'] as List<dynamic>?;
        if (coords == null || coords.length < 2) continue;

        final lng = (coords[0] as num).toDouble();
        final lat = (coords[1] as num).toDouble();

        final name = props['name'] as String?;
        final street = props['street'] as String?;
        final housenumber = props['housenumber'] as String?;
        final district = props['district'] as String? ?? props['city'] as String?;

        final title = name ??
            [street, housenumber].whereType<String>().join(' ').trim();
        if (title.isEmpty) continue;

        final subtitleParts = <String>[
          if (name != null && street != null && street != name) street,
          ?district,
        ];

        results.add(
          PlaceOption(
            id: 'photon-$i-${lat.toStringAsFixed(5)}-${lng.toStringAsFixed(5)}',
            title: title,
            subtitle: subtitleParts.isNotEmpty
                ? subtitleParts.join(' · ')
                : 'Calle en Cajamarca',
            position: LatLng(lat, lng),
            source: PlaceSource.street,
          ),
        );
      }

      return results;
    } catch (_) {
      return const [];
    }
  }
}
