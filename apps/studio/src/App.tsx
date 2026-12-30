import { Bus, Menu } from 'lucide-react';
import { useEffect, useState } from 'react';
import { TransitMap } from './components/Map/TransitMap';
import { RouteSidebar, type SidebarTab } from './components/Sidebar/RouteSidebar';
import { useRouteVariantsGeoJson, useTransitCatalog } from './hooks/useTransitData';
import type { RouteMetadata, UploadedGeoJsonLayer } from './types/transit';
import { validateRouteGeoJson } from './utils/geojsonValidator';

const PREVIEW_PALETTE = ['#9333EA', '#0891B2', '#DB2777', '#EA580C', '#4F46E5'];

export default function App() {
  const { routes, landmarks, loading: catalogLoading, error: catalogError } = useTransitCatalog();

  const [selectedRoute, setSelectedRoute] = useState<RouteMetadata | null>(null);
  const [visibleVariantIds, setVisibleVariantIds] = useState<Record<string, boolean>>({});
  const [showLandmarks, setShowLandmarks] = useState(true);
  const [showArrows, setShowArrows] = useState(true);
  const [activeTab, setActiveTab] = useState<SidebarTab>('routes');
  const [mobileMenuOpen, setMobileMenuOpen] = useState(false);

  const [uploadedLayers, setUploadedLayers] = useState<UploadedGeoJsonLayer[]>([]);
  const [uploadError, setUploadError] = useState<string | null>(null);
  const [fitKey, setFitKey] = useState('');

  const {
    variantsMap,
    loading: variantsLoading,
    error: variantsError,
  } = useRouteVariantsGeoJson(selectedRoute);

  // Seleccionar la primera ruta automáticamente al cargar el catálogo
  useEffect(() => {
    if (!selectedRoute && routes.length > 0) {
      const first = routes[0];
      setSelectedRoute(first);
      setVisibleVariantIds(
        Object.fromEntries(first.variantes.map((v) => [v.id, true]))
      );
      setFitKey(`route-${first.id}-${Date.now()}`);
    }
  }, [routes, selectedRoute]);

  function handleSelectRoute(route: RouteMetadata) {
    setSelectedRoute(route);
    setVisibleVariantIds(Object.fromEntries(route.variantes.map((v) => [v.id, true])));
    setFitKey(`route-${route.id}-${Date.now()}`);
  }

  function handleToggleVariant(variantId: string) {
    setVisibleVariantIds((prev) => ({
      ...prev,
      [variantId]: !prev[variantId],
    }));
  }

  async function handleFilesImported(fileList: FileList | File[]) {
    const files = Array.from(fileList);
    setUploadError(null);

    const newLayers: UploadedGeoJsonLayer[] = [];

    for (const file of files) {
      try {
        const text = await file.text();
        const parsed: unknown = JSON.parse(text);
        const { normalized, validation } = validateRouteGeoJson(parsed);

        if (!normalized) {
          setUploadError(`"${file.name}": ${validation.errors[0] ?? 'GeoJSON inválido.'}`);
          continue;
        }

        const color = PREVIEW_PALETTE[(uploadedLayers.length + newLayers.length) % PREVIEW_PALETTE.length];
        newLayers.push({
          id: `${file.name}-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
          fileName: file.name,
          color,
          data: normalized,
          validation,
          visible: true,
        });
      } catch {
        setUploadError(`No se pudo leer "${file.name}". Asegúrate de que sea un archivo JSON/GeoJSON válido.`);
      }
    }

    if (newLayers.length > 0) {
      setUploadedLayers((prev) => [...newLayers, ...prev]);
      setActiveTab('validator');
      setFitKey(`upload-${Date.now()}`);
    }
  }

  function handleToggleUploadedVisibility(id: string) {
    setUploadedLayers((prev) =>
      prev.map((layer) => (layer.id === id ? { ...layer, visible: !layer.visible } : layer))
    );
  }

  function handleRemoveUploadedLayer(id: string) {
    setUploadedLayers((prev) => prev.filter((layer) => layer.id !== id));
  }

  function handleClearUploadedLayers() {
    setUploadedLayers([]);
    setUploadError(null);
  }

  return (
    <div className="flex h-screen w-screen overflow-hidden bg-slate-100">
      {/* Sidebar fijo en escritorio */}
      <div className="hidden h-full w-96 shrink-0 md:block">
        <RouteSidebar
          activeTab={activeTab}
          onTabChange={setActiveTab}
          routes={routes}
          selectedRoute={selectedRoute}
          onSelectRoute={handleSelectRoute}
          variantsMap={variantsMap}
          variantsLoading={variantsLoading}
          variantsError={variantsError}
          visibleVariantIds={visibleVariantIds}
          onToggleVariant={handleToggleVariant}
          showLandmarks={showLandmarks}
          landmarksCount={landmarks.length}
          onToggleLandmarks={() => setShowLandmarks((prev) => !prev)}
          uploadedLayers={uploadedLayers}
          uploadError={uploadError}
          onFilesSelected={handleFilesImported}
          onToggleUploadedVisibility={handleToggleUploadedVisibility}
          onRemoveUploadedLayer={handleRemoveUploadedLayer}
          onClearUploadedLayers={handleClearUploadedLayers}
          catalogLoading={catalogLoading}
          catalogError={catalogError}
        />
      </div>

      {/* Drawer móvil */}
      {mobileMenuOpen && (
        <div className="fixed inset-0 z-[1000] flex md:hidden">
          <div className="h-full w-[88vw] max-w-sm shadow-2xl">
            <RouteSidebar
              activeTab={activeTab}
              onTabChange={setActiveTab}
              routes={routes}
              selectedRoute={selectedRoute}
              onSelectRoute={(route) => {
                handleSelectRoute(route);
                setMobileMenuOpen(false);
              }}
              variantsMap={variantsMap}
              variantsLoading={variantsLoading}
              variantsError={variantsError}
              visibleVariantIds={visibleVariantIds}
              onToggleVariant={handleToggleVariant}
              showLandmarks={showLandmarks}
              landmarksCount={landmarks.length}
              onToggleLandmarks={() => setShowLandmarks((prev) => !prev)}
              uploadedLayers={uploadedLayers}
              uploadError={uploadError}
              onFilesSelected={handleFilesImported}
              onToggleUploadedVisibility={handleToggleUploadedVisibility}
              onRemoveUploadedLayer={handleRemoveUploadedLayer}
              onClearUploadedLayers={handleClearUploadedLayers}
              catalogLoading={catalogLoading}
              catalogError={catalogError}
              onCloseMobile={() => setMobileMenuOpen(false)}
            />
          </div>
          <div
            className="flex-1 bg-slate-900/40 backdrop-blur-[1px]"
            onClick={() => setMobileMenuOpen(false)}
          />
        </div>
      )}

      {/* Área principal del mapa */}
      <main className="relative h-full w-full flex-1">
        {/* Botón flotante para abrir el menú en móvil */}
        <button
          type="button"
          onClick={() => setMobileMenuOpen(true)}
          className="absolute left-3 top-3 z-[400] flex items-center gap-2 rounded-xl border border-slate-200 bg-white/95 px-3 py-2 text-xs font-semibold text-slate-800 shadow-md backdrop-blur md:hidden"
        >
          <Menu className="h-4 w-4 text-blue-600" />
          <Bus className="h-4 w-4 text-blue-600" />
          <span>{selectedRoute ? selectedRoute.codigo : '¡Baja!'}</span>
        </button>

        <TransitMap
          selectedRoute={selectedRoute}
          variantsMap={variantsMap}
          visibleVariantIds={visibleVariantIds}
          landmarks={landmarks}
          showLandmarks={showLandmarks}
          showArrows={showArrows}
          onToggleArrows={() => setShowArrows((prev) => !prev)}
          uploadedLayers={uploadedLayers}
          fitKey={fitKey}
          onFilesDropped={handleFilesImported}
        />
      </main>
    </div>
  );
}
