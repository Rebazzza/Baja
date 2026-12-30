import L from 'leaflet';
import { Marker, Popup } from 'react-leaflet';
import type { Landmark, LandmarkCategory } from '../../types/transit';

interface LandmarksLayerProps {
  landmarks: Landmark[];
  visible: boolean;
}

const CATEGORY_STYLES: Record<LandmarkCategory, { bg: string; label: string }> = {
  universidad: { bg: '#4F46E5', label: 'Universidad' },
  comercial: { bg: '#EA580C', label: 'Comercial' },
  salud: { bg: '#DC2626', label: 'Salud' },
  turismo: { bg: '#0D9488', label: 'Turismo' },
  transporte: { bg: '#2563EB', label: 'Transporte' },
  institucional: { bg: '#7C3AED', label: 'Institucional' },
};

function createLandmarkIcon(category: LandmarkCategory): L.DivIcon {
  const { bg } = CATEGORY_STYLES[category];
  return L.divIcon({
    className: 'landmark-pin-icon',
    iconSize: [26, 26],
    iconAnchor: [13, 24],
    popupAnchor: [0, -24],
    html: `
      <div style="display:flex;align-items:center;justify-content:center;width:26px;height:26px;">
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
          <path d="M12 2C7.86 2 4.5 5.36 4.5 9.5C4.5 15.12 12 22 12 22C12 22 19.5 15.12 19.5 9.5C19.5 5.36 16.14 2 12 2Z" fill="${bg}" stroke="#FFFFFF" stroke-width="2"/>
          <circle cx="12" cy="9.5" r="2.8" fill="#FFFFFF"/>
        </svg>
      </div>
    `,
  });
}

export function LandmarksLayer({ landmarks, visible }: LandmarksLayerProps) {
  if (!visible) return null;

  return (
    <>
      {landmarks.map((lm) => {
        const style = CATEGORY_STYLES[lm.categoria];
        return (
          <Marker
            key={lm.id}
            position={[lm.coordenadas.lat, lm.coordenadas.lng]}
            icon={createLandmarkIcon(lm.categoria)}
          >
            <Popup>
              <div className="min-w-[200px] max-w-[240px] space-y-1.5 text-xs">
                <div className="flex items-start justify-between gap-2">
                  <p className="font-semibold leading-snug text-slate-900">{lm.nombre}</p>
                  <span
                    className="shrink-0 rounded-full px-2 py-0.5 text-[10px] font-medium text-white"
                    style={{ backgroundColor: style.bg }}
                  >
                    {style.label}
                  </span>
                </div>
                {lm.referencia && <p className="text-slate-600">{lm.referencia}</p>}
                {lm.alias.length > 0 && (
                  <div className="flex flex-wrap gap-1 pt-0.5">
                    {lm.alias.map((alias) => (
                      <span
                        key={alias}
                        className="rounded bg-slate-100 px-1.5 py-0.5 text-[10px] text-slate-700"
                      >
                        {alias}
                      </span>
                    ))}
                  </div>
                )}
                <p className="pt-1 font-mono text-[10px] text-slate-400">
                  {lm.coordenadas.lat.toFixed(4)}, {lm.coordenadas.lng.toFixed(4)}
                </p>
              </div>
            </Popup>
          </Marker>
        );
      })}
    </>
  );
}
