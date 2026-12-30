import distance from '@turf/distance';
import { lineString, point } from '@turf/helpers';
import length from '@turf/length';
import type { Geometry, Position } from 'geojson';
import type { GeoJsonValidationResult, RouteFeatureCollection } from '../types/transit';

// Bounding box aproximado de Cajamarca y alrededores (incluye Baños del Inca, Aeropuerto, Llacanora)
const CAJAMARCA_BOUNDS = {
  minLat: -7.35,
  maxLat: -6.95,
  minLng: -78.70,
  maxLng: -78.30,
};

export function normalizeToFeatureCollection(raw: unknown): RouteFeatureCollection | null {
  if (!raw || typeof raw !== 'object') return null;
  const obj = raw as Record<string, unknown>;

  if (obj.type === 'FeatureCollection' && Array.isArray(obj.features)) {
    return obj as unknown as RouteFeatureCollection;
  }

  if (obj.type === 'Feature' && obj.geometry) {
    return {
      type: 'FeatureCollection',
      features: [obj as unknown as RouteFeatureCollection['features'][number]],
    };
  }

  if (obj.type === 'LineString' || obj.type === 'MultiLineString') {
    return {
      type: 'FeatureCollection',
      features: [
        {
          type: 'Feature',
          properties: {},
          geometry: obj as unknown as Geometry,
        },
      ],
    };
  }

  return null;
}

export function extractPositionLines(fc: RouteFeatureCollection): Position[][] {
  const lines: Position[][] = [];

  for (const feature of fc.features) {
    if (!feature?.geometry) continue;
    const geom = feature.geometry;

    if (geom.type === 'LineString' && Array.isArray(geom.coordinates)) {
      lines.push(geom.coordinates);
    } else if (geom.type === 'MultiLineString' && Array.isArray(geom.coordinates)) {
      for (const part of geom.coordinates) {
        if (Array.isArray(part)) {
          lines.push(part);
        }
      }
    }
  }

  return lines;
}

export function extractLatLngLines(fc: RouteFeatureCollection): [number, number][][] {
  return extractPositionLines(fc)
    .map((coords) =>
      coords
        .filter((pos) => Array.isArray(pos) && pos.length >= 2 && Number.isFinite(pos[0]) && Number.isFinite(pos[1]))
        .map((pos): [number, number] => [pos[1], pos[0]])
    )
    .filter((line) => line.length >= 2);
}

export function validateRouteGeoJson(raw: unknown): {
  normalized: RouteFeatureCollection | null;
  validation: GeoJsonValidationResult;
} {
  const errors: string[] = [];
  const warnings: string[] = [];

  const normalized = normalizeToFeatureCollection(raw);
  if (!normalized) {
    return {
      normalized: null,
      validation: {
        isValid: false,
        errors: ['El archivo no es un GeoJSON válido (se esperaba FeatureCollection, Feature o LineString).'],
        warnings: [],
        featureCount: 0,
        lineCount: 0,
        vertexCount: 0,
        totalDistanceKm: 0,
        maxSegmentMeters: 0,
      },
    };
  }

  const featureCount = normalized.features.length;
  if (featureCount === 0) {
    errors.push('El FeatureCollection no contiene ninguna geometría (features vacío).');
  }

  const lines = extractPositionLines(normalized);
  if (lines.length === 0) {
    errors.push('No se encontraron geometrías de tipo LineString o MultiLineString.');
  }

  let vertexCount = 0;
  let totalDistanceKm = 0;
  let maxSegmentMeters = 0;
  let outOfBoundsPoints = 0;
  let startPoint: [number, number] | undefined;
  let endPoint: [number, number] | undefined;

  for (const coords of lines) {
    if (coords.length < 2) {
      warnings.push('Una de las líneas tiene menos de 2 puntos y fue ignorada.');
      continue;
    }

    vertexCount += coords.length;

    if (!startPoint) {
      startPoint = [coords[0][1], coords[0][0]];
    }
    const lastCoord = coords[coords.length - 1];
    endPoint = [lastCoord[1], lastCoord[0]];

    try {
      const turfLine = lineString(coords);
      totalDistanceKm += length(turfLine, { units: 'kilometers' });
    } catch {
      errors.push('Error al calcular la longitud: verifica que todas las coordenadas sean [longitud, latitud] numéricas.');
    }

    for (let i = 0; i < coords.length; i++) {
      const [lng, lat] = coords[i];
      if (
        lat < CAJAMARCA_BOUNDS.minLat ||
        lat > CAJAMARCA_BOUNDS.maxLat ||
        lng < CAJAMARCA_BOUNDS.minLng ||
        lng > CAJAMARCA_BOUNDS.maxLng
      ) {
        outOfBoundsPoints++;
      }

      if (i > 0) {
        const segMeters = distance(point(coords[i - 1]), point(coords[i]), { units: 'meters' });
        if (segMeters > maxSegmentMeters) {
          maxSegmentMeters = segMeters;
        }
      }
    }
  }

  if (outOfBoundsPoints > 0) {
    warnings.push(
      `${outOfBoundsPoints} punto(s) están fuera del área de Cajamarca. Verifica que el orden sea [longitud, latitud].`
    );
  }

  if (maxSegmentMeters > 500) {
    warnings.push(
      `Salto máximo entre vértices de ${Math.round(maxSegmentMeters)} m. Considera agregar más puntos intermedios para seguir las calles con precisión.`
    );
  }

  if (lines.length > 1) {
    warnings.push(`El archivo contiene ${lines.length} segmentos de línea separados; lo ideal para un recorrido continuo es un solo LineString.`);
  }

  return {
    normalized,
    validation: {
      isValid: errors.length === 0,
      errors,
      warnings,
      featureCount,
      lineCount: lines.length,
      vertexCount,
      totalDistanceKm: Number(totalDistanceKm.toFixed(2)),
      maxSegmentMeters: Math.round(maxSegmentMeters),
      startPoint,
      endPoint,
    },
  };
}

export interface DirectionArrow {
  lat: number;
  lng: number;
  angle: number;
}

/**
 * Calcula puntos intermedios con ángulo de orientación para dibujar flechas
 * direccionales sobre trazados de calles de un solo sentido.
 */
export function computeDirectionArrows(
  lines: [number, number][][],
  intervalMeters = 450
): DirectionArrow[] {
  const arrows: DirectionArrow[] = [];

  for (const line of lines) {
    if (line.length < 2) continue;

    let accumulated = intervalMeters * 0.45;

    for (let i = 0; i < line.length - 1; i++) {
      const [lat1, lng1] = line[i];
      const [lat2, lng2] = line[i + 1];
      const segLen = distance(point([lng1, lat1]), point([lng2, lat2]), { units: 'meters' });

      if (segLen < 10) continue;

      const dLng = lng2 - lng1;
      const dLat = lat2 - lat1;
      // Ángulo en grados para rotación CSS (0deg = apunta a la derecha/este, -90 = norte)
      // Ajustamos por latitud media (~ -7.16°) donde cos(lat) ≈ 0.992
      const angle = (Math.atan2(-dLat, dLng * Math.cos((lat1 * Math.PI) / 180)) * 180) / Math.PI;

      accumulated += segLen;
      if (accumulated >= intervalMeters) {
        arrows.push({
          lat: (lat1 + lat2) / 2,
          lng: (lng1 + lng2) / 2,
          angle,
        });
        accumulated = 0;
      }
    }
  }

  return arrows;
}
