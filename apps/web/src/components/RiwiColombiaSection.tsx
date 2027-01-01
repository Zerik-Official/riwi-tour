import { useState } from 'react';
import { Box, MapPin, Maximize2, Navigation, Play } from 'lucide-react';
import { CAMPUSES, directionsUrl, type Campus, type CampusId } from '../data/campuses';
import type { Locale } from '../types/analytics';
import ColombiaRiwiMap from './ColombiaRiwiMap';
import { Skeleton } from './Skeleton';
import './colombia.css';

const COPY = {
  es: {
    title: 'Encuentra tu sede RIWI',
    intro: 'Estamos en cuatro ciudades de Colombia. Elige una para ver dónde queda y cómo llegar.',
    list: 'Sedes',
    wholeMap: 'Ver todo el país',
    campus: (city: string) => `Sede ${city}`,
    pending: 'Dirección por confirmar',
    directions: 'Cómo llegar',
    tour: 'Iniciar recorrido 3D',
    maquette: 'Ver la maqueta',
    source: 'Cartografía: DANE, Marco Geoestadístico Nacional 2025, a través de',
  },
  en: {
    title: 'Find your RIWI campus',
    intro: 'We are in four cities of Colombia. Choose one to see where it is and how to get there.',
    list: 'Campuses',
    wholeMap: 'See the whole country',
    campus: (city: string) => `${city} campus`,
    pending: 'Address to be confirmed',
    directions: 'Get directions',
    tour: 'Start 3D tour',
    maquette: 'See the model',
    source: 'Cartography: DANE, Marco Geoestadístico Nacional 2025, through',
  },
} as const;

interface RiwiColombiaSectionProps {
  locale: Locale;
  onStartTour: () => void;
}

/** Campuses of RIWI on a map of the country, with the information of the chosen one below. */
export default function RiwiColombiaSection({ locale, onStartTour }: RiwiColombiaSectionProps) {
  const copy = COPY[locale];
  const [selected, setSelected] = useState<CampusId>('barranquilla');
  const [isClose, setIsClose] = useState(false);
  const campus = CAMPUSES.find(({ id }) => id === selected)!;

  const select = (id: CampusId) => {
    setSelected(id);
    setIsClose(true);
  };

  return (
    <section id="sedes" className="riwi-colombia-section" aria-labelledby="colombia-title">
      <div className="colombia-inner">
        <header className="colombia-header">
          <h2 id="colombia-title">{copy.title}</h2>
          <p>{copy.intro}</p>
        </header>
        <div className="colombia-campuses" role="group" aria-label={copy.list}>
          {CAMPUSES.map(({ id, city, region }) => (
            <button key={id} type="button" aria-pressed={id === selected} onClick={() => select(id)}>
              <strong>{city}</strong>
              <span>{region}</span>
            </button>
          ))}
        </div>
        <div className="colombia-stage">
          <ColombiaRiwiMap selected={selected} isClose={isClose} onSelect={select} />
          {isClose && (
            <button type="button" className="colombia-whole" onClick={() => setIsClose(false)}>
              <Maximize2 aria-hidden="true" />
              {copy.wholeMap}
            </button>
          )}
        </div>
        <div className="colombia-result" aria-live="polite">
          <CampusCard key={campus.id} campus={campus} locale={locale} onStartTour={onStartTour} />
        </div>
        <small className="colombia-source">
          {copy.source}{' '}
          <a href="https://github.com/ytolosa/mapas-colombia" target="_blank" rel="noreferrer">mapas-colombia</a>,{' '}
          <a href="https://creativecommons.org/licenses/by/4.0/" target="_blank" rel="noreferrer">CC BY 4.0</a>.
        </small>
      </div>
    </section>
  );
}

function CampusCard({ campus, locale, onStartTour }: { campus: Campus; locale: Locale; onStartTour: () => void }) {
  const copy = COPY[locale];
  const { city, address, photo, about, id } = campus;
  return (
    <article className="colombia-card">
      {photo && (
        <div className="colombia-photo" data-cutout={photo.isCutout}>
          {!photo.isCutout && <Skeleton />}
          <img src={`${import.meta.env.BASE_URL}${photo.src}`} alt={photo.alt[locale]} width={photo.width} height={photo.height} loading="lazy" />
        </div>
      )}
      <div className="colombia-card-text">
        <h3>{copy.campus(city)}</h3>
        <p className="colombia-address">
          <MapPin aria-hidden="true" />
          {address ? `${address}, ${city}` : copy.pending}
        </p>
        <p>{about[locale]}</p>
        {address && (
          <div className="colombia-actions">
            {id === 'barranquilla' && (
              <>
                <button type="button" className="colombia-main-action" onClick={onStartTour}><Play aria-hidden="true" />{copy.tour}</button>
                <a href="#maqueta"><Box aria-hidden="true" />{copy.maquette}</a>
              </>
            )}
            <a href={directionsUrl(campus)} target="_blank" rel="noreferrer"><Navigation aria-hidden="true" />{copy.directions}</a>
          </div>
        )}
      </div>
    </article>
  );
}
