import type { Feature, FeatureCollection, Geometry, LineString, MultiLineString } from 'geojson';

export type RouteSegmentType = 'ida' | 'vuelta' | 'circular' | 'ramal';

export type RouteStatus = 'activa' | 'desvio_temporal' | 'en_revision';

export interface RouteVariant {
  id: string;
  tipo: RouteSegmentType;
  etiqueta: string;
  geojson_url: string;
  color_trazo?: string;
  horario_especifico?: string;
  notas?: string;
}

export interface RouteFares {
  general: number;
  universitario?: number;
  escolar?: number;
  tramo_largo?: number;
  nocturna?: number;
  feriado?: number;
}

export interface RouteMetadata {
  id: string;
  codigo: string;
  empresa: string;
  colores: string[];
  descripcion_visual: string;
  letrero_frontal?: string;
  foto_url?: string;
  tarifas: RouteFares;
  horario_aprox: string;
  frecuencia_min: number;
  estado: RouteStatus;
  variantes: RouteVariant[];
  ultima_verificacion: string;
  notas?: string;
}

export type LandmarkCategory =
  | 'universidad'
  | 'comercial'
  | 'salud'
  | 'turismo'
  | 'transporte'
  | 'institucional';

export interface Landmark {
  id: string;
  nombre: string;
  categoria: LandmarkCategory;
  coordenadas: {
    lat: number;
    lng: number;
  };
  alias: string[];
  referencia?: string;
}

export type RouteGeometry = LineString | MultiLineString;

export type RouteFeature = Feature<RouteGeometry, Record<string, unknown>>;

export type RouteFeatureCollection = FeatureCollection<Geometry, Record<string, unknown>>;

export interface GeoJsonValidationResult {
  isValid: boolean;
  errors: string[];
  warnings: string[];
  featureCount: number;
  lineCount: number;
  vertexCount: number;
  totalDistanceKm: number;
  maxSegmentMeters: number;
  startPoint?: [number, number]; // [lat, lng]
  endPoint?: [number, number]; // [lat, lng]
}

export interface UploadedGeoJsonLayer {
  id: string;
  fileName: string;
  color: string;
  data: RouteFeatureCollection;
  validation: GeoJsonValidationResult;
  visible: boolean;
}
