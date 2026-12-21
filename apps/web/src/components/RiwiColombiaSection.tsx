import { useState } from 'react';
import type { Locale } from '../types/analytics';
import ColombiaRiwiMap, { type CampusId } from './ColombiaRiwiMap';
import RiwiLogo from './RiwiLogo';
import CityPhotoCarousel from './CityPhotoCarousel';
import './colombia.css';

const campuses: Record<CampusId, { name: string; region: string; photo: string; author: string; source: string; license: string; licenseUrl: string; es: string[]; en: string[] }> = {
  barranquilla: { name: 'Barranquilla', region: 'Atlántico', photo: 'barranquilla.webp', author: 'Jdvillalobos', source: 'https://commons.wikimedia.org/wiki/File:GranMalecon1.jpg', license: 'CC BY-SA 4.0', licenseUrl: 'https://creativecommons.org/licenses/by-sa/4.0/', es: ['Carnaval de Barranquilla', 'Río Magdalena', 'Cultura caribeña', 'Calle 40 #46-223'], en: ['Barranquilla Carnival', 'Magdalena River', 'Caribbean culture', 'Calle 40 #46-223'] },
  medellin: { name: 'Medellín', region: 'Antioquia', photo: 'medellin.webp', author: 'Hanumann', source: 'https://commons.wikimedia.org/wiki/File:Medellin_Panorama.jpg', license: 'CC BY 2.0', licenseUrl: 'https://creativecommons.org/licenses/by/2.0/', es: ['Innovación', 'Feria de las Flores', 'Cultura emprendedora', 'Ecosistema tecnológico'], en: ['Innovation', 'Flower Festival', 'Entrepreneurship', 'Technology ecosystem'] },
  armenia: { name: 'Armenia', region: 'Quindío', photo: 'armenia.webp', author: 'Louise Wolff (Darina)', source: 'https://commons.wikimedia.org/wiki/File:Armenia,_Quindio,_Colombia.jpg', license: 'CC BY-SA 2.5', licenseUrl: 'https://creativecommons.org/licenses/by-sa/2.5/', es: ['Eje Cafetero', 'Cultura cafetera', 'Naturaleza y biodiversidad', 'Talento tecnológico regional'], en: ['Coffee region', 'Coffee culture', 'Nature and biodiversity', 'Regional technology talent'] },
  'san-andres': { name: 'San Andrés', region: 'Archipiélago', photo: 'san-andres.webp', author: 'Mario Carvajal', source: 'https://commons.wikimedia.org/wiki/File:Panor%C3%A1mica_de_San_Andr%C3%A9s_Islas.jpg', license: 'CC BY 3.0', licenseUrl: 'https://creativecommons.org/licenses/by/3.0/', es: ['Mar de los siete colores', 'Cultura isleña', 'Diversidad cultural', 'Entorno caribeño'], en: ['Sea of seven colors', 'Island culture', 'Cultural diversity', 'Caribbean surroundings'] },
};

export default function RiwiColombiaSection({ locale, onStartTour }: { locale: Locale; onStartTour: () => void }) {
  const [selected, setSelected] = useState<CampusId>('barranquilla');
  const [preview, setPreview] = useState<CampusId | null>(null);
  const city = campuses[preview ?? selected];
  const isBarranquilla = (preview ?? selected) === 'barranquilla';
  return (
    <section id="sedes" className="riwi-colombia-section" aria-labelledby="colombia-title">
      <div className="colombia-inner">
        <header className="colombia-header">
          <RiwiLogo variant="white" className="h-9" />
          <h2 id="colombia-title">{locale === 'es' ? 'Sedes RIWI en Colombia' : 'RIWI campuses in Colombia'}</h2>
          <p>{locale === 'es' ? 'Impulsamos talento TI de Colombia para el mundo' : 'Empowering Colombian tech talent for the world'}</p>
          <span>Barranquilla · Medellín · Armenia · San Andrés</span>
        </header>
        <div className="colombia-layout">
          <div className="colombia-map-wrap">
            <ColombiaRiwiMap selected={preview ?? selected} onSelect={id => { setSelected(id); setPreview(null); }} onPreview={setPreview} onLeave={() => setPreview(null)} />
            <small>Cartografía: DANE, Marco Geoestadístico Nacional 2025; <a href="https://github.com/ytolosa/mapas-colombia" target="_blank" rel="noreferrer">mapas-colombia</a>, <a href="https://creativecommons.org/licenses/by/4.0/" target="_blank" rel="noreferrer">CC BY 4.0</a>.</small>
          </div>
          <article className="colombia-card" aria-live="polite">
            <CityPhotoCarousel key={preview ?? selected} campus={preview ?? selected} locale={locale} />
            <div className="colombia-card-body">
              <h3>{city.name} <span>· {city.region}</span></h3>
              <ul>{city[locale].map(item => <li key={item}>{item}</li>)}</ul>
              {isBarranquilla && <p className="colombia-card-badge">{locale === 'es' ? 'Sede protagonista del recorrido 3D' : 'Featured 3D tour campus'}</p>}
              {isBarranquilla ? <button type="button" onClick={onStartTour}>{locale === 'es' ? 'Iniciar recorrido 3D' : 'Start 3D tour'} →</button> : <a className="colombia-card-action" href="https://riwi.io/" target="_blank" rel="noreferrer">{locale === 'es' ? 'Conoce RIWI' : 'Discover RIWI'} →</a>}

              {selected !== 'barranquilla' && <button className="colombia-reset" type="button" onClick={() => { setSelected('barranquilla'); setPreview(null); }}>{locale === 'es' ? 'Volver a Barranquilla' : 'Return to Barranquilla'}</button>}
            </div>
          </article>
        </div>
      </div>
    </section>
  );
}
