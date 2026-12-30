import L from 'leaflet';
import { Fragment, useMemo } from 'react';
import { CircleMarker, Marker, Polyline, Popup, Tooltip } from 'react-leaflet';
import type { GeoJsonValidationResult, RouteFeatureCollection } from '../../types/transit';
import { computeDirectionArrows, extractLatLngLines } from '../../utils/geojsonValidator';

interface RoutePolylineLayerProps {
  data: RouteFeatureCollection;
  color: string;
  label: string;
  subtitle?: string;
  dashed?: boolean;
  showArrows?: boolean;
  validation?: GeoJsonValidationResult;
}

function createArrowIcon(angle: number, color: string): L.DivIcon {
  return L.divIcon({
    className: 'direction-arrow-icon',
    iconSize: [18, 18],
    iconAnchor: [9, 9],
    html: `
      <div style="transform: rotate(${angle}deg); width: 18px; height: 18px; display: flex; align-items: center; justify-content: center;">
        <svg width="16" height="16" viewBox="0 0 16 16" fill="none" xmlns="http://www.w3.org/2000/svg">
          <path d="M3 3L13 8L3 13L5.6 8L3 3Z" fill="${color}" stroke="#FFFFFF" stroke-width="1.4" stroke-linejoin="round"/>
        </svg>
      </div>
    `,
  });
}

export function RoutePolylineLayer({
  data,
  color,
  label,
  subtitle,
  dashed = false,
  showArrows = true,
  validation,
}: RoutePolylineLayerProps) {
  const lines = useMemo(() => extractLatLngLines(data), [data]);

  const arrows = useMemo(() => {
    if (!showArrows) return [];
    return computeDirectionArrows(lines, 420);
  }, [lines, showArrows]);

  if (lines.length === 0) return null;

  const startPoint = validation?.startPoint ?? lines[0]?.[0];
  const lastLine = lines[lines.length - 1];
  const endPoint = validation?.endPoint ?? lastLine?.[lastLine.length - 1];

  return (
    <>
      {lines.map((positions, idx) => (
        <Fragment key={`${label}-line-${idx}`}>
          {/* Halo blanco inferior para contraste sobre el mapa */}
          <Polyline
            positions={positions}
            pathOptions={{
              color: '#FFFFFF',
              weight: 8,
              opacity: 0.85,
              lineCap: 'round',
              lineJoin: 'round',
            }}
            interactive={false}
          />
          <Polyline
            positions={positions}
            pathOptions={{
              color,
              weight: 4.5,
              opacity: 0.95,
              dashArray: dashed ? '8 8' : undefined,
              lineCap: 'round',
              lineJoin: 'round',
            }}
          >
            <Popup>
              <div className="min-w-[180px] text-xs">
                <p className="font-semibold text-slate-900">{label}</p>
                {subtitle && <p className="mt-0.5 text-slate-600">{subtitle}</p>}
                {validation && (
                  <p className="mt-1.5 text-[11px] text-slate-500">
                    {validation.totalDistanceKm} km · {validation.vertexCount} vértices
                  </p>
                )}
              </div>
            </Popup>
          </Polyline>
        </Fragment>
      ))}

      {arrows.map((arrow, idx) => (
        <Marker
          key={`${label}-arrow-${idx}`}
          position={[arrow.lat, arrow.lng]}
          icon={createArrowIcon(arrow.angle, color)}
          interactive={false}
        />
      ))}

      {startPoint && (
        <CircleMarker
          center={startPoint}
          radius={6}
          pathOptions={{
            color: '#FFFFFF',
            weight: 2,
            fillColor: color,
            fillOpacity: 1,
          }}
        >
          <Tooltip direction="top" offset={[0, -6]}>
            <span className="text-xs font-medium">Inicio: {label}</span>
          </Tooltip>
        </CircleMarker>
      )}

      {endPoint && (
        <CircleMarker
          center={endPoint}
          radius={6}
          pathOptions={{
            color,
            weight: 2.5,
            fillColor: '#FFFFFF',
            fillOpacity: 1,
          }}
        >
          <Tooltip direction="top" offset={[0, -6]}>
            <span className="text-xs font-medium">Fin: {label}</span>
          </Tooltip>
        </CircleMarker>
      )}
    </>
  );
}
