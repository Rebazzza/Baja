import 'package:latlong2/latlong.dart';

enum RouteSegmentType {
  ida,
  vuelta,
  circular,
  ramal;

  static RouteSegmentType fromString(String value) {
    return RouteSegmentType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RouteSegmentType.ida,
    );
  }

  String get displayLabel {
    switch (this) {
      case RouteSegmentType.ida:
        return 'Ida';
      case RouteSegmentType.vuelta:
        return 'Vuelta';
      case RouteSegmentType.circular:
        return 'Circular';
      case RouteSegmentType.ramal:
        return 'Ramal';
    }
  }
}

class RouteVariant {
  const RouteVariant({
    required this.id,
    required this.tipo,
    required this.etiqueta,
    required this.geojsonUrl,
    this.colorTrazo,
    this.horarioEspecifico,
    this.notas,
  });

  final String id;
  final RouteSegmentType tipo;
  final String etiqueta;
  final String geojsonUrl;
  final String? colorTrazo;
  final String? horarioEspecifico;
  final String? notas;

  /// Convierte `/data/geojson/...` a la ruta de asset Flutter `assets/data/geojson/...`
  String get assetPath {
    final normalized = geojsonUrl.startsWith('/') ? geojsonUrl.substring(1) : geojsonUrl;
    return 'assets/$normalized';
  }

  factory RouteVariant.fromJson(Map<String, dynamic> json) {
    return RouteVariant(
      id: json['id'] as String,
      tipo: RouteSegmentType.fromString(json['tipo'] as String? ?? 'ida'),
      etiqueta: json['etiqueta'] as String,
      geojsonUrl: json['geojson_url'] as String,
      colorTrazo: json['color_trazo'] as String?,
      horarioEspecifico: json['horario_especifico'] as String?,
      notas: json['notas'] as String?,
    );
  }
}

class RouteFares {
  const RouteFares({
    required this.general,
    this.universitario,
    this.escolar,
    this.tramoLargo,
    this.nocturna,
    this.feriado,
  });

  final double general;
  final double? universitario;
  final double? escolar;
  final double? tramoLargo;
  final double? nocturna;
  final double? feriado;

  factory RouteFares.fromJson(Map<String, dynamic> json) {
    double? toDouble(dynamic v) => v == null ? null : (v as num).toDouble();
    return RouteFares(
      general: (json['general'] as num).toDouble(),
      universitario: toDouble(json['universitario']),
      escolar: toDouble(json['escolar']),
      tramoLargo: toDouble(json['tramo_largo']),
      nocturna: toDouble(json['nocturna']),
      feriado: toDouble(json['feriado']),
    );
  }

  List<({String label, double amount})> get entries {
    final list = <({String label, double amount})>[
      (label: 'General', amount: general),
    ];
    if (universitario != null) list.add((label: 'Universitario', amount: universitario!));
    if (escolar != null) list.add((label: 'Escolar', amount: escolar!));
    if (tramoLargo != null) list.add((label: 'Tramo largo', amount: tramoLargo!));
    if (nocturna != null) list.add((label: 'Nocturna', amount: nocturna!));
    if (feriado != null) list.add((label: 'Feriado', amount: feriado!));
    return list;
  }
}

class RouteMetadata {
  const RouteMetadata({
    required this.id,
    required this.codigo,
    required this.empresa,
    required this.colores,
    required this.descripcionVisual,
    required this.tarifas,
    required this.horarioAprox,
    required this.frecuenciaMin,
    required this.estado,
    required this.variantes,
    required this.ultimaVerificacion,
    this.letreroFrontal,
    this.fotoUrl,
    this.notas,
  });

  final String id;
  final String codigo;
  final String empresa;
  final List<String> colores;
  final String descripcionVisual;
  final String? letreroFrontal;
  final String? fotoUrl;
  final RouteFares tarifas;
  final String horarioAprox;
  final int frecuenciaMin;
  final String estado;
  final List<RouteVariant> variantes;
  final String ultimaVerificacion;
  final String? notas;

  factory RouteMetadata.fromJson(Map<String, dynamic> json) {
    return RouteMetadata(
      id: json['id'] as String,
      codigo: json['codigo'] as String,
      empresa: json['empresa'] as String,
      colores: (json['colores'] as List<dynamic>).map((e) => e as String).toList(),
      descripcionVisual: json['descripcion_visual'] as String,
      letreroFrontal: json['letrero_frontal'] as String?,
      fotoUrl: json['foto_url'] as String?,
      tarifas: RouteFares.fromJson(json['tarifas'] as Map<String, dynamic>),
      horarioAprox: json['horario_aprox'] as String,
      frecuenciaMin: (json['frecuencia_min'] as num).toInt(),
      estado: json['estado'] as String? ?? 'activa',
      variantes: (json['variantes'] as List<dynamic>)
          .map((e) => RouteVariant.fromJson(e as Map<String, dynamic>))
          .toList(),
      ultimaVerificacion: json['ultima_verificacion'] as String? ?? '',
      notas: json['notas'] as String?,
    );
  }
}

class Landmark {
  const Landmark({
    required this.id,
    required this.nombre,
    required this.categoria,
    required this.posicion,
    required this.alias,
    this.referencia,
  });

  final String id;
  final String nombre;
  final String categoria;
  final LatLng posicion;
  final List<String> alias;
  final String? referencia;

  factory Landmark.fromJson(Map<String, dynamic> json) {
    final coords = json['coordenadas'] as Map<String, dynamic>;
    return Landmark(
      id: json['id'] as String,
      nombre: json['nombre'] as String,
      categoria: json['categoria'] as String,
      posicion: LatLng(
        (coords['lat'] as num).toDouble(),
        (coords['lng'] as num).toDouble(),
      ),
      alias: (json['alias'] as List<dynamic>).map((e) => e as String).toList(),
      referencia: json['referencia'] as String?,
    );
  }
}

class LoadedVariantGeometry {
  const LoadedVariantGeometry({
    required this.variant,
    required this.polylines,
    required this.distanceKm,
  });

  final RouteVariant variant;
  final List<List<LatLng>> polylines;
  final double distanceKm;
}
