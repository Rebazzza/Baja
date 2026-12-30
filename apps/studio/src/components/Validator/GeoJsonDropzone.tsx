import {
  AlertTriangle,
  CheckCircle2,
  Eye,
  EyeOff,
  FileJson,
  Trash2,
  Upload,
  XCircle,
} from 'lucide-react';
import { useRef, useState, type ChangeEvent, type DragEvent } from 'react';
import type { UploadedGeoJsonLayer } from '../../types/transit';

interface GeoJsonDropzoneProps {
  layers: UploadedGeoJsonLayer[];
  uploadError: string | null;
  onFilesSelected: (files: FileList | File[]) => void;
  onToggleVisibility: (id: string) => void;
  onRemoveLayer: (id: string) => void;
  onClearAll: () => void;
}

export function GeoJsonDropzone({
  layers,
  uploadError,
  onFilesSelected,
  onToggleVisibility,
  onRemoveLayer,
  onClearAll,
}: GeoJsonDropzoneProps) {
  const inputRef = useRef<HTMLInputElement>(null);
  const [dragging, setDragging] = useState(false);

  function handleFileChange(e: ChangeEvent<HTMLInputElement>) {
    if (e.target.files && e.target.files.length > 0) {
      onFilesSelected(e.target.files);
      e.target.value = '';
    }
  }

  function handleDragOver(e: DragEvent<HTMLDivElement>) {
    e.preventDefault();
    setDragging(true);
  }

  function handleDragLeave(e: DragEvent<HTMLDivElement>) {
    e.preventDefault();
    setDragging(false);
  }

  function handleDrop(e: DragEvent<HTMLDivElement>) {
    e.preventDefault();
    setDragging(false);
    if (e.dataTransfer.files && e.dataTransfer.files.length > 0) {
      onFilesSelected(e.dataTransfer.files);
    }
  }

  return (
    <div className="space-y-4">
      <div
        onClick={() => inputRef.current?.click()}
        onDragOver={handleDragOver}
        onDragLeave={handleDragLeave}
        onDrop={handleDrop}
        className={`cursor-pointer rounded-xl border-2 border-dashed p-5 text-center transition ${
          dragging
            ? 'border-blue-500 bg-blue-50'
            : 'border-slate-300 bg-slate-50/70 hover:border-blue-400 hover:bg-blue-50/40'
        }`}
      >
        <input
          ref={inputRef}
          type="file"
          accept=".geojson,.json,application/geo+json,application/json"
          multiple
          className="hidden"
          onChange={handleFileChange}
        />
        <Upload className="mx-auto h-7 w-7 text-blue-600" />
        <p className="mt-2 text-xs font-semibold text-slate-800">
          Importar o arrastrar archivo .geojson
        </p>
        <p className="mt-1 text-[11px] text-slate-500">
          También puedes soltar el archivo directamente sobre el mapa.
        </p>
      </div>

      {uploadError && (
        <div className="flex items-start gap-2 rounded-lg border border-red-200 bg-red-50 p-3 text-xs text-red-700">
          <XCircle className="mt-0.5 h-4 w-4 shrink-0" />
          <span>{uploadError}</span>
        </div>
      )}

      {layers.length > 0 && (
        <div className="space-y-2.5">
          <div className="flex items-center justify-between">
            <h3 className="text-xs font-semibold uppercase tracking-wide text-slate-500">
              Trazados en vista previa ({layers.length})
            </h3>
            <button
              type="button"
              onClick={onClearAll}
              className="text-xs font-medium text-red-600 hover:text-red-700"
            >
              Limpiar todo
            </button>
          </div>

          {layers.map((layer) => {
            const { validation } = layer;
            return (
              <div
                key={layer.id}
                className="rounded-xl border border-slate-200 bg-white p-3 shadow-xs"
              >
                <div className="flex items-start justify-between gap-2">
                  <div className="flex min-w-0 items-center gap-2">
                    <span
                      className="h-3.5 w-3.5 shrink-0 rounded-full border border-white shadow-xs"
                      style={{ backgroundColor: layer.color }}
                    />
                    <FileJson className="h-4 w-4 shrink-0 text-slate-400" />
                    <p className="truncate text-xs font-semibold text-slate-800" title={layer.fileName}>
                      {layer.fileName}
                    </p>
                  </div>
                  <div className="flex shrink-0 items-center gap-1">
                    <button
                      type="button"
                      onClick={() => onToggleVisibility(layer.id)}
                      className="rounded-md p-1 text-slate-500 hover:bg-slate-100 hover:text-slate-700"
                      title={layer.visible ? 'Ocultar capa' : 'Mostrar capa'}
                    >
                      {layer.visible ? <Eye className="h-4 w-4" /> : <EyeOff className="h-4 w-4" />}
                    </button>
                    <button
                      type="button"
                      onClick={() => onRemoveLayer(layer.id)}
                      className="rounded-md p-1 text-slate-400 hover:bg-red-50 hover:text-red-600"
                      title="Eliminar vista previa"
                    >
                      <Trash2 className="h-4 w-4" />
                    </button>
                  </div>
                </div>

                {/* Métricas de validación */}
                <div className="mt-2.5 grid grid-cols-3 gap-1.5 rounded-lg bg-slate-50 p-2 text-center">
                  <div>
                    <p className="text-[10px] text-slate-500">Distancia</p>
                    <p className="text-xs font-semibold text-slate-800">
                      {validation.totalDistanceKm} km
                    </p>
                  </div>
                  <div>
                    <p className="text-[10px] text-slate-500">Vértices</p>
                    <p className="text-xs font-semibold text-slate-800">
                      {validation.vertexCount}
                    </p>
                  </div>
                  <div>
                    <p className="text-[10px] text-slate-500">Salto máx.</p>
                    <p className="text-xs font-semibold text-slate-800">
                      {validation.maxSegmentMeters} m
                    </p>
                  </div>
                </div>

                {/* Estado y alertas */}
                <div className="mt-2 space-y-1">
                  {validation.isValid && validation.warnings.length === 0 && (
                    <div className="flex items-center gap-1.5 text-[11px] font-medium text-emerald-700">
                      <CheckCircle2 className="h-3.5 w-3.5 shrink-0" />
                      <span>GeoJSON válido y listo para guardar en /public/data/geojson/</span>
                    </div>
                  )}

                  {validation.errors.map((err, idx) => (
                    <div
                      key={idx}
                      className="flex items-start gap-1.5 rounded-md bg-red-50 px-2 py-1 text-[11px] text-red-700"
                    >
                      <XCircle className="mt-0.5 h-3.5 w-3.5 shrink-0" />
                      <span>{err}</span>
                    </div>
                  ))}

                  {validation.warnings.map((warn, idx) => (
                    <div
                      key={idx}
                      className="flex items-start gap-1.5 rounded-md bg-amber-50 px-2 py-1 text-[11px] text-amber-800"
                    >
                      <AlertTriangle className="mt-0.5 h-3.5 w-3.5 shrink-0" />
                      <span>{warn}</span>
                    </div>
                  ))}
                </div>
              </div>
            );
          })}
        </div>
      )}

      {layers.length === 0 && (
        <div className="rounded-xl border border-slate-200 bg-white p-3.5 text-xs text-slate-600">
          <p className="font-semibold text-slate-800">Flujo sugerido para validar rutas:</p>
          <ol className="mt-1.5 list-decimal space-y-1 pl-4 text-[11px] leading-relaxed">
            <li>
              Dibuja tu trazado en <span className="font-medium text-slate-800">geojson.io</span> o{' '}
              <span className="font-medium text-slate-800">brouter.de</span> y expórtalo como{' '}
              <code className="rounded bg-slate-100 px-1">.geojson</code>.
            </li>
            <li>Arrástralo aquí para verificar sentido de calles, saltos y cobertura.</li>
            <li>
              Cuando esté correcto, guárdalo en{' '}
              <code className="rounded bg-slate-100 px-1">public/data/geojson/</code> y regístralo
              en <code className="rounded bg-slate-100 px-1">routes_metadata.json</code>.
            </li>
          </ol>
        </div>
      )}
    </div>
  );
}
