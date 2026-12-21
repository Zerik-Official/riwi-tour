import geography from '../data/geo/colombia.json';

export type CampusId = 'barranquilla' | 'medellin' | 'armenia' | 'san-andres';

const campuses: { id: CampusId; label: string; coordinates: [number, number] }[] = [
  { id: 'barranquilla', label: 'Barranquilla', coordinates: [-74.7964, 10.9685] },
  { id: 'medellin', label: 'Medellín', coordinates: [-75.5636, 6.2518] },
  { id: 'armenia', label: 'Armenia', coordinates: [-75.6811, 4.5339] },
  { id: 'san-andres', label: 'San Andrés', coordinates: [-81.7006, 12.5847] },
];

const project = ([lon, lat]: number[]) => [(lon + 83) * 31, (14 - lat) * 31] as const;
const polygonPath = (geometry: { type: string; coordinates: unknown }) => {
  const polygons = geometry.type === 'Polygon' ? [geometry.coordinates] : geometry.coordinates;
  return (polygons as number[][][][]).flatMap(polygon => polygon.map(ring => ring.map((point, i) => {
    const [x, y] = project(point);
    return `${i ? 'L' : 'M'}${x.toFixed(1)} ${y.toFixed(1)}`;
  }).join(' ') + ' Z')).join(' ');
};

export default function ColombiaRiwiMap({ selected, onSelect, onPreview, onLeave }: {
  selected: CampusId; onSelect: (id: CampusId) => void; onPreview: (id: CampusId) => void; onLeave: () => void;
}) {
  const [bx, by] = project(campuses[0].coordinates);
  return (
    <svg className="colombia-map" viewBox="0 0 540 585" role="group" aria-label="Sedes RIWI en Colombia">
      <defs><pattern id="map-dots" width="6" height="6" patternUnits="userSpaceOnUse"><circle cx="2" cy="2" r="1" fill="#38bdf8" opacity=".5" /></pattern></defs>
      {geography.features.map((feature, i) => <path key={i} d={polygonPath(feature.geometry)} fill="url(#map-dots)" stroke="#51a9eb" strokeWidth="1.1" />)}
      {campuses.slice(1).map(c => { const [x, y] = project(c.coordinates); return <line key={c.id} x1={bx} y1={by} x2={x} y2={y} className={selected === c.id ? 'campus-line active' : 'campus-line'} />; })}
      {campuses.map(c => { const [x, y] = project(c.coordinates); return (
        <g key={c.id} transform={`translate(${x},${y})`} role="button" tabIndex={0} aria-label={c.label} aria-pressed={selected === c.id}
          className={`campus-marker ${selected === c.id ? 'active' : ''}`} onMouseEnter={() => onPreview(c.id)} onMouseLeave={onLeave} onFocus={() => onPreview(c.id)} onBlur={onLeave} onClick={() => onSelect(c.id)} onKeyDown={e => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); onSelect(c.id); } }}>
          <circle className="campus-halo" r="20" /><circle r="13" fill="#6b5ce7" stroke="#70d7ff" strokeWidth="2" />
          <image href={`${import.meta.env.BASE_URL}assets/riwi-logo-white.png`} x="-10" y="-3.5" width="20" height="7" />
          <text x="17" y="4">{c.label}</text>
        </g>
      ); })}
    </svg>
  );
}
