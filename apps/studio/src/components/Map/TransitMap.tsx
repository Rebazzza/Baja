import L from 'leaflet';
import { Compass, Layers, Navigation, Upload } from 'lucide-react';
import { useEffect, useRef, useState, type DragEvent } from 'react';
import { MapContainer, TileLayer, ZoomControl, useMap } from 'react-leaflet';
import type { LoadedVariantGeoJson } from '../../hooks/useTransitData';
import type {
  Landmark,
  RouteMetadata,
  RouteSegmentType,
  UploadedGeoJsonLayer,
} from '../../types/transit';
import { extractLatLngLines } from '../../utils/geojsonValidator';
import { LandmarksLayer } from './LandmarksLayer';
import { RoutePolylineLayer } from './RoutePolylineLayer';

export const CAJAMARCA_CENTER: [number, number] = [-7.1617, -78.5128];
const DEFAULT_ZOOM = 14;

const FALLBACK_VARIANT_COLORS: Record<RouteSegmentType, string> = {
  ida: '#2563EB',
  vuelta: '#DC2626',
  circular: '#059669',
  ramal: '#D97706',
};

type BaseMapStyle = 'osm' | 'voyager' | 'satellite';

const BASE_MAP_ORDER: BaseMapStyle[] = ['osm', 'voyager', 'satellite'];

const BASE_MAPS: Record<BaseMapStyle, { name: string; url: string; attribution: string; maxZoom: number }> = {
  osm: {
    name: 'Calles OSM',
    url: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    attribution: '&copy; OpenStreetMap contributors',
    maxZoom: 19,
  },
  voyager: {
    name: 'Mapa Claro',
    url: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
    attribution: '&copy; OpenStreetMap contributors &copy; CARTO',
    maxZoom: 19,
  },
  satellite: {
    name: 'Satélite',
    url: 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}',
    attribution: 'Tiles &copy; Esri',
    maxZoom: 19,
  },
};

function MapLifecycleController({
  mapRef,
  boundsPoints,
  fitKey,
}: {
  mapRef: React.MutableRefObject<L.Map | null>;
  boundsPoints: [number, number][];
  fitKey: string;
}) {
  const map = useMap();

  useEffect(() => {
    mapRef.current = map;
    // Asegurar que Leaflet recalcule correctamente el tamaño del contenedor
    const timer = window.setTimeout(() => {
      map.invalidateSize();
    }, 150);

    const handleResize = () => map.invalidateSize();
    window.addEventListener('resize', handleResize);

    return () => {
      window.clearTimeout(timer);
      window.removeEventListener('resize', handleResize);
    };
  }, [map, mapRef]);

  useEffect(() => {
    if (!fitKey || boundsPoints.length < 2) return;
    const bounds = L.latLngBounds(boundsPoints);
    if (bounds.isValid()) {
      map.fitBounds(bounds, { padding: [48, 48], maxZoom: 16 });
    }
  }, [fitKey, boundsPoints, map]);

  return null;
}

interface TransitMapProps {
  selectedRoute: RouteMetadata | null;
  variantsMap: Record<string, LoadedVariantGeoJson>;
  visibleVariantIds: Record<string, boolean>;
  landmarks: Landmark[];
  showLandmarks: boolean;
  showArrows: boolean;
  onToggleArrows: () => void;
  uploadedLayers: UploadedGeoJsonLayer[];
  fitKey: string;
  onFilesDropped: (files: FileList | File[]) => void;
}

export function TransitMap({
  selectedRoute,
  variantsMap,
  visibleVariantIds,
  landmarks,
  showLandmarks,
  showArrows,
  onToggleArrows,
  uploadedLayers,
  fitKey,
  onFilesDropped,
}: TransitMapProps) {
  const mapRef = useRef<L.Map | null>(null);
  const [baseMap, setBaseMap] = useState<BaseMapStyle>('osm');
  const [isDragging, setIsDragging] = useState(false);

  const boundsPoints: [number, number][] = [];
  if (selectedRoute) {
    for (const variant of selectedRoute.variantes) {
      if (!visibleVariantIds[variant.id]) continue;
      const loaded = variantsMap[variant.id];
      if (!loaded) continue;
      for (const line of extractLatLngLines(loaded.data)) {
        boundsPoints.push(...line);
      }
    }
  }
  for (const layer of uploadedLayers) {
    if (!layer.visible) continue;
    for (const line of extractLatLngLines(layer.data)) {
      boundsPoints.push(...line);
    }
  }

  function handleDragOver(e: DragEvent<HTMLDivElement>) {
    e.preventDefault();
    e.stopPropagation();
    if (!isDragging) setIsDragging(true);
  }

  function handleDragLeave(e: DragEvent<HTMLDivElement>) {
    e.preventDefault();
    e.stopPropagation();
    if (e.currentTarget === e.target) {
      setIsDragging(false);
    }
  }

  function handleDrop(e: DragEvent<HTMLDivElement>) {
    e.preventDefault();
    e.stopPropagation();
    setIsDragging(false);
    if (e.dataTransfer.files && e.dataTransfer.files.length > 0) {
      onFilesDropped(e.dataTransfer.files);
    }
  }

  function cycleBaseMap() {
    setBaseMap((prev) => {
      const idx = BASE_MAP_ORDER.indexOf(prev);
      return BASE_MAP_ORDER[(idx + 1) % BASE_MAP_ORDER.length];
    });
  }

  function handleResetCenter() {
    mapRef.current?.setView(CAJAMARCA_CENTER, DEFAULT_ZOOM, { animate: true });
  }

  const activeTile = BASE_MAPS[baseMap];

  return (
    <div
      className="relative h-full w-full"
      onDragOver={handleDragOver}
      onDragLeave={handleDragLeave}
      onDrop={handleDrop}
    >
      <MapContainer
        center={CAJAMARCA_CENTER}
        zoom={DEFAULT_ZOOM}
        className="h-full w-full"
        zoomControl={false}
      >
        <ZoomControl position="bottomright" />
        <TileLayer
          key={baseMap}
          url={activeTile.url}
          attribution={activeTile.attribution}
          maxZoom={activeTile.maxZoom}
        />

        <MapLifecycleController mapRef={mapRef} boundsPoints={boundsPoints} fitKey={fitKey} />

        {/* Trazados de la ruta seleccionada */}
        {selectedRoute?.variantes.map((variant) => {
          if (!visibleVariantIds[variant.id]) return null;
          const loaded = variantsMap[variant.id];
          if (!loaded) return null;

          const color = variant.color_trazo ?? FALLBACK_VARIANT_COLORS[variant.tipo];
          return (
            <RoutePolylineLayer
              key={variant.id}
              data={loaded.data}
              color={color}
              label={`${selectedRoute.codigo} — ${variant.etiqueta}`}
              subtitle={variant.notas}
              dashed={variant.tipo === 'ramal'}
              showArrows={showArrows}
              validation={loaded.validation}
            />
          );
        })}

        {/* Capas GeoJSON locales cargadas en el validador */}
        {uploadedLayers.map((layer) =>
          layer.visible ? (
            <RoutePolylineLayer
              key={layer.id}
              data={layer.data}
              color={layer.color}
              label={`[Local] ${layer.fileName}`}
              subtitle="Vista previa temporal de validación"
              showArrows={showArrows}
              validation={layer.validation}
            />
          ) : null
        )}

        {/* Puntos de referencia de Cajamarca */}
        <LandmarksLayer landmarks={landmarks} visible={showLandmarks} />
      </MapContainer>

      {/* Controles flotantes fuera de MapContainer para no interferir con Leaflet */}
      <div className="pointer-events-auto absolute right-3 top-3 z-[400] flex flex-wrap items-center justify-end gap-2">
        <button
          type="button"
          onClick={onToggleArrows}
          className={`flex items-center gap-1.5 rounded-lg border px-2.5 py-2 text-xs font-medium shadow-sm backdrop-blur transition ${
            showArrows
              ? 'border-blue-200 bg-blue-50/95 text-blue-700'
              : 'border-slate-200 bg-white/95 text-slate-600 hover:bg-slate-50'
          }`}
          title="Mostrar u ocultar flechas de sentido"
        >
          <Navigation className="h-4 w-4" />
          <span className="hidden sm:inline">Sentido</span>
        </button>

        <button
          type="button"
          onClick={cycleBaseMap}
          className="flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white/95 px-2.5 py-2 text-xs font-medium text-slate-700 shadow-sm backdrop-blur transition hover:bg-slate-50"
          title="Cambiar estilo de mapa base (OSM / Claro / Satélite)"
        >
          <Layers className="h-4 w-4 text-slate-600" />
          <span className="hidden sm:inline">{activeTile.name}</span>
        </button>

        <button
          type="button"
          onClick={handleResetCenter}
          className="flex items-center gap-1.5 rounded-lg border border-slate-200 bg-white/95 px-2.5 py-2 text-xs font-medium text-slate-700 shadow-sm backdrop-blur transition hover:bg-slate-50"
          title="Centrar mapa en Cajamarca"
        >
          <Compass className="h-4 w-4 text-blue-600" />
          <span className="hidden sm:inline">Cajamarca</span>
        </button>
      </div>

      {/* Overlay de arrastrar y soltar GeoJSON */}
      {isDragging && (
        <div className="pointer-events-none absolute inset-0 z-[500] flex items-center justify-center bg-blue-950/35 p-6 backdrop-blur-[2px]">
          <div className="flex max-w-sm flex-col items-center rounded-2xl border-2 border-dashed border-blue-400 bg-white/95 px-8 py-6 text-center shadow-xl">
            <Upload className="mb-2 h-10 w-10 text-blue-600" />
            <p className="text-sm font-semibold text-slate-900">
              Suelta tu archivo .geojson aquí
            </p>
            <p className="mt-1 text-xs text-slate-500">
              Se dibujará en el mapa y validaremos su geometría, distancia y vértices.
            </p>
          </div>
        </div>
      )}
    </div>
  );
}
