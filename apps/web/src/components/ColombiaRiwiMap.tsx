import type { CSSProperties } from 'react';
import { CAMPUSES, type Campus, type CampusId } from '../data/campuses';
import { COLOMBIA_DEPARTMENTS } from '../data/geo/colombiaPaths';

const VIEW = { width: 540, height: 585 };
const COUNTRY = 'colombia-country';

/** Same projection as `scripts/build-map.mjs`. */
const place = ({ coordinates: [longitude, latitude] }: Campus) => ({ x: (longitude + 83) * 31, y: (14 - latitude) * 31 });

interface ColombiaRiwiMapProps {
  selected: CampusId;
  /** Whether the map is close to the selected campus instead of showing the whole country. */
  isClose: boolean;
  onSelect: (id: CampusId) => void;
}

/**
 * Map of Colombia as a raised board, where the department of the selected campus stands out. Its pins repeat the list of
 * campuses for the pointer, so screen readers and the keyboard only find the list.
 */
export default function ColombiaRiwiMap({ selected, isClose, onSelect }: ColombiaRiwiMapProps) {
  const campus = CAMPUSES.find(({ id }) => id === selected)!;
  const focus = isClose ? place(campus) : { x: VIEW.width / 2, y: VIEW.height / 2 };
  const view = { '--map-x': focus.x, '--map-y': focus.y, '--map-zoom': isClose ? campus.zoom : 1 } as CSSProperties;
  const raised = COLOMBIA_DEPARTMENTS.find(({ code }) => code === campus.department)!;

  return (
    <svg className="colombia-map" viewBox={`0 0 ${VIEW.width} ${VIEW.height}`} style={view} aria-hidden="true">
      <defs>
        <g id={COUNTRY}>{COLOMBIA_DEPARTMENTS.map(({ code, path }) => <path key={code} d={path} />)}</g>
      </defs>
      <g className="colombia-map-view">
        <use href={`#${COUNTRY}`} className="colombia-shadow" />
        <use href={`#${COUNTRY}`} className="colombia-side" />
        <use href={`#${COUNTRY}`} className="colombia-land" />
        <g key={raised.code} className="colombia-raised">
          <path d={raised.path} className="colombia-raised-side" />
          <path d={raised.path} className="colombia-raised-top" />
        </g>
        {CAMPUSES.map((option) => {
          const { x, y } = place(option);
          return (
            <g key={option.id} transform={`translate(${x} ${y})`}>
              <g className="campus-pin" data-selected={option.id === selected} onClick={() => onSelect(option.id)}>
                <circle r="26" className="campus-pin-target" />
                <path d="M0 0C-3-7-11-11-11-20a11 11 0 1 1 22 0C11-11 3-7 0 0Z" />
                <circle cy="-20" r="4.2" className="campus-pin-eye" />
                <text x="16" y="-15">{option.city}</text>
              </g>
            </g>
          );
        })}
      </g>
    </svg>
  );
}
