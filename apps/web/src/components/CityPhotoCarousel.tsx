import { useState } from 'react';
import type { Locale } from '../types/analytics';
import type { CampusId } from './ColombiaRiwiMap';

type Photo = { file: string; es: string; en: string; author: string; source: string; license: string; licenseUrl: string };
const commons = 'https://commons.wikimedia.org/wiki/File:';
const cc = 'https://creativecommons.org/licenses/';
const photos: Record<CampusId, Photo[]> = {
  barranquilla: [
    { file: 'carnaval.webp', es: 'Carnaval de Barranquilla', en: 'Barranquilla Carnival', author: 'Michele Mariani', source: commons + 'Carnaval_de_Barranquilla.jpg', license: 'CC BY-SA 2.0', licenseUrl: cc + 'by-sa/2.0/' },
    { file: 'barranquilla.webp', es: 'Gran Malecón del Río', en: 'Gran Malecón riverfront', author: 'Jdvillalobos', source: commons + 'GranMalecon1.jpg', license: 'CC BY-SA 4.0', licenseUrl: cc + 'by-sa/4.0/' },
    { file: 'ventana.webp', es: 'Ventana al Mundo, Barranquilla', en: 'Ventana al Mundo, Barranquilla', author: 'Araad1992', source: commons + 'La_ventana_al_mundo.jpg', license: 'CC BY-SA 4.0', licenseUrl: cc + 'by-sa/4.0/' },
  ],
  medellin: [
    { file: 'silleteros.webp', es: 'Silletas del Desfile de Silleteros, Medellín', en: 'Flower displays from the Silleteros Parade, Medellín', author: 'SajoR', source: commons + 'Desfile_de_Silleteros2007-(15)Medellin.JPG', license: 'CC BY-SA 2.5', licenseUrl: cc + 'by-sa/2.5/' },
    { file: 'comuna.webp', es: 'Escaleras de la Comuna 13, Medellín', en: 'Comuna 13 escalators, Medellín', author: 'Juan Gómez', source: commons + 'Escaleras_el%C3%A9ctricas_de_la_comuna_13%2C_Medell%C3%ADn_-_04.jpg', license: 'CC BY 2.0', licenseUrl: cc + 'by/2.0/' },
    { file: 'metro.webp', es: 'Metro de Medellín, estación Estadio', en: 'Medellín Metro, Estadio station', author: 'SajoR', source: commons + 'Metro_de_Medellin3.JPG', license: 'Dominio público / Public domain', licenseUrl: 'https://commons.wikimedia.org/wiki/Template:PD-self' },
  ],
  armenia: [
    { file: 'cafe.webp', es: 'Cafetal en Quimbaya, Quindío', en: 'Coffee plantation in Quimbaya, Quindío', author: 'Shaun McRae', source: commons + 'Cafe_Quimbaya_2005-08-27.jpg', license: 'CC BY 2.5', licenseUrl: cc + 'by/2.5/' },
    { file: 'cocora.webp', es: 'Valle de Cocora, Salento, Quindío', en: 'Cocora Valley, Salento, Quindío', author: 'Juan.gui99', source: commons + 'Valle_de_Cocora_Salento.jpg', license: 'CC BY-SA 4.0', licenseUrl: cc + 'by-sa/4.0/' },
    { file: 'armenia.webp', es: 'Armenia, Quindío', en: 'Armenia, Quindío', author: 'Louise Wolff (Darina)', source: commons + 'Armenia,_Quindio,_Colombia.jpg', license: 'CC BY-SA 2.5', licenseUrl: cc + 'by-sa/2.5/' },
  ],
  'san-andres': [
    { file: 'san-andres.webp', es: 'Mar de los siete colores, San Andrés', en: 'Sea of seven colors, San Andrés', author: 'Mario Carvajal', source: commons + 'Panor%C3%A1mica_de_San_Andr%C3%A9s_Islas.jpg', license: 'CC BY 3.0', licenseUrl: cc + 'by/3.0/' },
    { file: 'johnny.webp', es: 'Johnny Cay, San Andrés', en: 'Johnny Cay, San Andrés', author: 'Jorge Dos Oceanos', source: commons + 'Johnny_Cay.jpg', license: 'CC BY-SA 3.0', licenseUrl: cc + 'by-sa/3.0/' },
  ],
};

export default function CityPhotoCarousel({ campus, locale }: { campus: CampusId; locale: Locale }) {
  const [index, setIndex] = useState(0);
  const list = photos[campus];
  const photo = list[index];
  const move = (step: number) => setIndex(current => (current + step + list.length) % list.length);
  return (
    <figure className="city-photos" aria-label={locale === 'es' ? 'Fotografías de la sede' : 'Campus photographs'}>
      <img key={photo.file} src={`${import.meta.env.BASE_URL}assets/riwi-cities/${photo.file}`} alt={photo[locale]} width={1280} height={560} />
      <div className="city-photos-shade" aria-hidden="true" />
      <figcaption className="city-photos-caption">
        <strong>{photo[locale]}</strong>
        <span>{locale === 'es' ? 'Foto adaptada' : 'Adapted photo'}: <a href={photo.source} target="_blank" rel="noreferrer">{photo.author}</a> · <a href={photo.licenseUrl} target="_blank" rel="noreferrer">{photo.license}</a></span>
      </figcaption>
      {list.length > 1 && <>
        <button type="button" className="city-photo-arrow previous" aria-label={locale === 'es' ? 'Fotografía anterior' : 'Previous photograph'} onClick={() => move(-1)}>‹</button>
        <button type="button" className="city-photo-arrow next" aria-label={locale === 'es' ? 'Fotografía siguiente' : 'Next photograph'} onClick={() => move(1)}>›</button>
        <div className="city-photo-dots" aria-label={locale === 'es' ? 'Seleccionar fotografía' : 'Choose photograph'}>
          {list.map((item, i) => <button key={item.file} type="button" aria-label={`${item[locale]} (${i + 1}/${list.length})`} aria-current={i === index ? 'true' : undefined} onClick={() => setIndex(i)} />)}
        </div>
      </>}
    </figure>
  );
}
