import {
  Bus,
  Calendar,
  Clock,
  Eye,
  EyeOff,
  FileUp,
  Info,
  MapPin,
  Route as RouteIcon,
  X,
} from 'lucide-react';
import type { LoadedVariantGeoJson } from '../../hooks/useTransitData';
import type {
  RouteMetadata,
  RouteSegmentType,
  UploadedGeoJsonLayer,
} from '../../types/transit';
import { GeoJsonDropzone } from '../Validator/GeoJsonDropzone';

export type SidebarTab = 'routes' | 'validator';

const VARIANT_TYPE_LABELS: Record<RouteSegmentType, { label: string; badgeClass: string; defaultColor: string }> = {
  ida: { label: 'Ida', badgeClass: 'bg-blue-100 text-blue-800', defaultColor: '#2563EB' },
  vuelta: { label: 'Vuelta', badgeClass: 'bg-red-100 text-red-800', defaultColor: '#DC2626' },
  circular: { label: 'Circular', badgeClass: 'bg-emerald-100 text-emerald-800', defaultColor: '#059669' },
  ramal: { label: 'Ramal', badgeClass: 'bg-amber-100 text-amber-800', defaultColor: '#D97706' },
};

const FARE_LABELS: Array<{ key: keyof RouteMetadata['tarifas']; label: string }> = [
  { key: 'general', label: 'General' },
  { key: 'universitario', label: 'Universitario' },
  { key: 'escolar', label: 'Escolar' },
  { key: 'tramo_largo', label: 'Tramo largo' },
  { key: 'nocturna', label: 'Nocturna' },
  { key: 'feriado', label: 'Feriado' },
];

interface RouteSidebarProps {
  activeTab: SidebarTab;
  onTabChange: (tab: SidebarTab) => void;
  routes: RouteMetadata[];
  selectedRoute: RouteMetadata | null;
  onSelectRoute: (route: RouteMetadata) => void;
  variantsMap: Record<string, LoadedVariantGeoJson>;
  variantsLoading: boolean;
  variantsError: string | null;
  visibleVariantIds: Record<string, boolean>;
  onToggleVariant: (variantId: string) => void;
  showLandmarks: boolean;
  landmarksCount: number;
  onToggleLandmarks: () => void;
  uploadedLayers: UploadedGeoJsonLayer[];
  uploadError: string | null;
  onFilesSelected: (files: FileList | File[]) => void;
  onToggleUploadedVisibility: (id: string) => void;
  onRemoveUploadedLayer: (id: string) => void;
  onClearUploadedLayers: () => void;
  catalogLoading: boolean;
  catalogError: string | null;
  onCloseMobile?: () => void;
}

export function RouteSidebar({
  activeTab,
  onTabChange,
  routes,
  selectedRoute,
  onSelectRoute,
  variantsMap,
  variantsLoading,
  variantsError,
  visibleVariantIds,
  onToggleVariant,
  showLandmarks,
  landmarksCount,
  onToggleLandmarks,
  uploadedLayers,
  uploadError,
  onFilesSelected,
  onToggleUploadedVisibility,
  onRemoveUploadedLayer,
  onClearUploadedLayers,
  catalogLoading,
  catalogError,
  onCloseMobile,
}: RouteSidebarProps) {
  return (
    <aside className="flex h-full w-full flex-col border-r border-slate-200 bg-slate-50">
      {/* Cabecera */}
      <div className="flex items-center justify-between border-b border-slate-200 bg-white px-4 py-3">
        <div className="flex items-center gap-2.5">
          <div className="flex h-9 w-9 items-center justify-center rounded-xl bg-blue-600 text-white shadow-xs">
            <Bus className="h-5 w-5" />
          </div>
          <div>
            <div className="flex items-center gap-2">
              <h1 className="text-base font-bold tracking-tight text-slate-900">¡Baja!</h1>
              <span className="rounded-full bg-blue-50 px-2 py-0.5 text-[10px] font-semibold text-blue-700">
                Cajamarca
              </span>
            </div>
            <p className="text-[11px] text-slate-500">Visor y Validador de Rutas · Paso 1</p>
          </div>
        </div>

        {onCloseMobile && (
          <button
            type="button"
            onClick={onCloseMobile}
            className="rounded-lg p-1.5 text-slate-500 hover:bg-slate-100 md:hidden"
            aria-label="Cerrar panel"
          >
            <X className="h-5 w-5" />
          </button>
        )}
      </div>

      {/* Control rápido de Puntos de Referencia */}
      <div className="border-b border-slate-200 bg-white px-4 py-2.5">
        <button
          type="button"
          onClick={onToggleLandmarks}
          className={`flex w-full items-center justify-between rounded-lg border px-3 py-2 text-xs font-medium transition ${
            showLandmarks
              ? 'border-teal-200 bg-teal-50/80 text-teal-800'
              : 'border-slate-200 bg-slate-50 text-slate-600 hover:bg-slate-100'
          }`}
        >
          <span className="flex items-center gap-2">
            <MapPin className="h-4 w-4" />
            Puntos de referencia ({landmarksCount})
          </span>
          <span className="text-[11px] font-semibold">
            {showLandmarks ? 'Visibles' : 'Ocultos'}
          </span>
        </button>
      </div>

      {/* Pestañas: Rutas / Validador */}
      <div className="grid grid-cols-2 border-b border-slate-200 bg-white p-1.5">
        <button
          type="button"
          onClick={() => onTabChange('routes')}
          className={`flex items-center justify-center gap-1.5 rounded-lg py-2 text-xs font-semibold transition ${
            activeTab === 'routes'
              ? 'bg-slate-900 text-white shadow-xs'
              : 'text-slate-600 hover:bg-slate-100'
          }`}
        >
          <RouteIcon className="h-3.5 w-3.5" />
          Rutas ({routes.length})
        </button>
        <button
          type="button"
          onClick={() => onTabChange('validator')}
          className={`flex items-center justify-center gap-1.5 rounded-lg py-2 text-xs font-semibold transition ${
            activeTab === 'validator'
              ? 'bg-slate-900 text-white shadow-xs'
              : 'text-slate-600 hover:bg-slate-100'
          }`}
        >
          <FileUp className="h-3.5 w-3.5" />
          Validador GeoJSON
          {uploadedLayers.length > 0 && (
            <span className="rounded-full bg-blue-500 px-1.5 py-0.2 text-[10px] text-white">
              {uploadedLayers.length}
            </span>
          )}
        </button>
      </div>

      {/* Contenido scrollable */}
      <div className="flex-1 overflow-y-auto p-4">
        {activeTab === 'validator' ? (
          <GeoJsonDropzone
            layers={uploadedLayers}
            uploadError={uploadError}
            onFilesSelected={onFilesSelected}
            onToggleVisibility={onToggleUploadedVisibility}
            onRemoveLayer={onRemoveUploadedLayer}
            onClearAll={onClearUploadedLayers}
          />
        ) : (
          <div className="space-y-4">
            {catalogLoading && (
              <p className="text-center text-xs text-slate-500">Cargando catálogo de rutas...</p>
            )}

            {catalogError && (
              <div className="rounded-lg border border-red-200 bg-red-50 p-3 text-xs text-red-700">
                {catalogError}
              </div>
            )}

            {/* Lista de líneas */}
            <div className="space-y-2">
              {routes.map((route) => {
                const isSelected = selectedRoute?.id === route.id;
                return (
                  <button
                    key={route.id}
                    type="button"
                    onClick={() => onSelectRoute(route)}
                    className={`w-full rounded-xl border p-3 text-left transition ${
                      isSelected
                        ? 'border-blue-500 bg-white ring-2 ring-blue-100'
                        : 'border-slate-200 bg-white hover:border-slate-300'
                    }`}
                  >
                    <div className="flex items-start justify-between gap-2">
                      <div className="min-w-0">
                        <div className="flex items-center gap-2">
                          <span className="text-sm font-bold text-slate-900">{route.codigo}</span>
                          <div className="flex items-center gap-1">
                            {route.colores.map((hex, i) => (
                              <span
                                key={`${route.id}-color-${i}`}
                                className="h-3.5 w-3.5 rounded-full border border-slate-300"
                                style={{ backgroundColor: hex }}
                                title={hex}
                              />
                            ))}
                          </div>
                        </div>
                        <p className="mt-0.5 truncate text-xs text-slate-600">{route.empresa}</p>
                      </div>
                      <span className="shrink-0 rounded-lg bg-slate-100 px-2 py-1 text-xs font-bold text-slate-800">
                        S/ {route.tarifas.general.toFixed(2)}
                      </span>
                    </div>

                    {route.letrero_frontal && (
                      <p className="mt-2 truncate rounded bg-slate-900 px-2 py-1 font-mono text-[10px] font-medium text-amber-300">
                        {route.letrero_frontal}
                      </p>
                    )}

                    <div className="mt-2 flex items-center justify-between text-[11px] text-slate-500">
                      <span>{route.variantes.length} recorrido(s)</span>
                      <span>Cada ~{route.frecuencia_min} min</span>
                    </div>
                  </button>
                );
              })}
            </div>

            {/* Panel de detalle de la ruta seleccionada */}
            {selectedRoute && (
              <div className="space-y-3 rounded-xl border border-slate-200 bg-white p-3.5 shadow-xs">
                <div className="flex items-center justify-between border-b border-slate-100 pb-2.5">
                  <div>
                    <h2 className="text-sm font-bold text-slate-900">
                      Detalle · {selectedRoute.codigo}
                    </h2>
                    <p className="text-[11px] text-slate-500">{selectedRoute.descripcion_visual}</p>
                  </div>
                  <span className="rounded-full bg-emerald-50 px-2 py-0.5 text-[10px] font-semibold capitalize text-emerald-700">
                    {selectedRoute.estado.replace('_', ' ')}
                  </span>
                </div>

                {/* Variantes / Recorridos en mapa */}
                <div className="space-y-2">
                  <p className="text-[11px] font-semibold uppercase tracking-wide text-slate-500">
                    Trazados en el mapa
                  </p>

                  {variantsLoading && (
                    <p className="text-xs text-slate-500">Cargando geometrías GeoJSON...</p>
                  )}

                  {variantsError && (
                    <p className="rounded-md bg-red-50 p-2 text-xs text-red-700">{variantsError}</p>
                  )}

                  {selectedRoute.variantes.map((variant) => {
                    const meta = VARIANT_TYPE_LABELS[variant.tipo];
                    const color = variant.color_trazo ?? meta.defaultColor;
                    const isVisible = !!visibleVariantIds[variant.id];
                    const loaded = variantsMap[variant.id];

                    return (
                      <div
                        key={variant.id}
                        className="rounded-lg border border-slate-200 bg-slate-50/70 p-2.5"
                      >
                        <div className="flex items-start justify-between gap-2">
                          <div className="min-w-0 flex-1">
                            <div className="flex items-center gap-1.5">
                              <span
                                className="h-2.5 w-5 shrink-0 rounded-full"
                                style={{ backgroundColor: color }}
                              />
                              <span
                                className={`rounded px-1.5 py-0.5 text-[10px] font-semibold ${meta.badgeClass}`}
                              >
                                {meta.label}
                              </span>
                            </div>
                            <p className="mt-1 text-xs font-medium text-slate-800">
                              {variant.etiqueta}
                            </p>
                            {variant.horario_especifico && (
                              <p className="mt-0.5 text-[11px] text-amber-700">
                                Horario especial: {variant.horario_especifico}
                              </p>
                            )}
                            {loaded && (
                              <p className="mt-0.5 text-[11px] text-slate-500">
                                {loaded.validation.totalDistanceKm} km ·{' '}
                                {loaded.validation.vertexCount} vértices
                              </p>
                            )}
                          </div>
                          <button
                            type="button"
                            onClick={() => onToggleVariant(variant.id)}
                            className={`rounded-lg p-1.5 transition ${
                              isVisible
                                ? 'bg-white text-slate-700 shadow-xs hover:bg-slate-100'
                                : 'text-slate-400 hover:bg-slate-200/60'
                            }`}
                            title={isVisible ? 'Ocultar trazado' : 'Mostrar trazado'}
                          >
                            {isVisible ? (
                              <Eye className="h-4 w-4" />
                            ) : (
                              <EyeOff className="h-4 w-4" />
                            )}
                          </button>
                        </div>
                      </div>
                    );
                  })}
                </div>

                {/* Tarifario */}
                <div className="space-y-1.5">
                  <p className="text-[11px] font-semibold uppercase tracking-wide text-slate-500">
                    Tarifas referenciales (PEN)
                  </p>
                  <div className="grid grid-cols-2 gap-1.5">
                    {FARE_LABELS.map(({ key, label }) => {
                      const val = selectedRoute.tarifas[key];
                      if (val === undefined) return null;
                      return (
                        <div
                          key={key}
                          className="flex items-center justify-between rounded-lg bg-slate-50 px-2.5 py-1.5 text-xs"
                        >
                          <span className="text-slate-600">{label}</span>
                          <span className="font-semibold text-slate-900">S/ {val.toFixed(2)}</span>
                        </div>
                      );
                    })}
                  </div>
                </div>

                {/* Horario y frecuencia */}
                <div className="grid grid-cols-2 gap-2 border-t border-slate-100 pt-2.5 text-xs">
                  <div className="flex items-center gap-1.5 text-slate-600">
                    <Clock className="h-3.5 w-3.5 text-slate-400" />
                    <span>{selectedRoute.horario_aprox}</span>
                  </div>
                  <div className="flex items-center gap-1.5 text-slate-600">
                    <Calendar className="h-3.5 w-3.5 text-slate-400" />
                    <span>Verif. {selectedRoute.ultima_verificacion}</span>
                  </div>
                </div>

                {selectedRoute.notas && (
                  <div className="flex items-start gap-2 rounded-lg bg-blue-50/70 p-2.5 text-[11px] leading-relaxed text-blue-900">
                    <Info className="mt-0.5 h-3.5 w-3.5 shrink-0 text-blue-600" />
                    <span>{selectedRoute.notas}</span>
                  </div>
                )}
              </div>
            )}
          </div>
        )}
      </div>
    </aside>
  );
}
