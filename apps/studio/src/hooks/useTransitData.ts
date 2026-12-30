import { useEffect, useState } from 'react';
import type {
  GeoJsonValidationResult,
  Landmark,
  RouteFeatureCollection,
  RouteMetadata,
} from '../types/transit';
import { validateRouteGeoJson } from '../utils/geojsonValidator';

export interface LoadedVariantGeoJson {
  variantId: string;
  data: RouteFeatureCollection;
  validation: GeoJsonValidationResult;
}

export function useTransitCatalog() {
  const [routes, setRoutes] = useState<RouteMetadata[]>([]);
  const [landmarks, setLandmarks] = useState<Landmark[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    let active = true;

    async function load() {
      try {
        setLoading(true);
        const [routesRes, landmarksRes] = await Promise.all([
          fetch('/data/routes_metadata.json'),
          fetch('/data/landmarks.json'),
        ]);

        if (!routesRes.ok) throw new Error('No se pudo cargar routes_metadata.json');
        if (!landmarksRes.ok) throw new Error('No se pudo cargar landmarks.json');

        const [routesData, landmarksData] = (await Promise.all([
          routesRes.json(),
          landmarksRes.json(),
        ])) as [RouteMetadata[], Landmark[]];

        if (active) {
          setRoutes(routesData);
          setLandmarks(landmarksData);
          setError(null);
        }
      } catch (err) {
        if (active) {
          setError(err instanceof Error ? err.message : 'Error cargando los datos base');
        }
      } finally {
        if (active) setLoading(false);
      }
    }

    load();
    return () => {
      active = false;
    };
  }, []);

  return { routes, landmarks, loading, error };
}

export function useRouteVariantsGeoJson(selectedRoute: RouteMetadata | null) {
  const [variantsMap, setVariantsMap] = useState<Record<string, LoadedVariantGeoJson>>({});
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!selectedRoute) {
      setVariantsMap({});
      setError(null);
      return;
    }

    let active = true;

    async function loadVariants() {
      setLoading(true);
      setError(null);
      try {
        const entries = await Promise.all(
          selectedRoute!.variantes.map(async (variant) => {
            const res = await fetch(variant.geojson_url);
            if (!res.ok) {
              throw new Error(`No se encontró ${variant.geojson_url}`);
            }
            const raw = await res.json();
            const { normalized, validation } = validateRouteGeoJson(raw);
            if (!normalized) {
              throw new Error(`GeoJSON inválido en ${variant.geojson_url}`);
            }
            return [
              variant.id,
              {
                variantId: variant.id,
                data: normalized,
                validation,
              } satisfies LoadedVariantGeoJson,
            ] as const;
          })
        );

        if (active) {
          setVariantsMap(Object.fromEntries(entries));
        }
      } catch (err) {
        if (active) {
          setError(err instanceof Error ? err.message : 'Error cargando trazados GeoJSON');
        }
      } finally {
        if (active) setLoading(false);
      }
    }

    loadVariants();
    return () => {
      active = false;
    };
  }, [selectedRoute]);

  return { variantsMap, loading, error };
}
