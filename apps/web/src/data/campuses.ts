import type { Locale } from '../types/analytics';

export type CampusId = 'barranquilla' | 'medellin' | 'armenia' | 'san-andres';

export interface Campus {
  id: CampusId;
  city: string;
  region: string;
  /** DIVIPOLA code of its department. */
  department: string;
  /** Longitude and latitude. */
  coordinates: readonly [number, number];
  /** How close the map gets to it. */
  zoom: number;
  /** Missing until RIWI confirms it. */
  address?: string;
  photo?: { src: string; width: number; height: number; alt: Record<Locale, string>; isCutout?: boolean };
  about: Record<Locale, string>;
}

/** Campuses of RIWI in Colombia, with confirmed information only. */
export const CAMPUSES: readonly Campus[] = [
  {
    id: 'barranquilla',
    city: 'Barranquilla',
    region: 'Atlántico',
    department: '08',
    coordinates: [-74.7964, 10.9685],
    zoom: 2.3,
    address: 'Calle 40 #46-223',
    photo: {
      src: 'assets/riwi-cities/riwi-barranquilla.webp',
      width: 900,
      height: 517,
      alt: { es: 'Fachada de la sede de Barranquilla', en: 'Facade of the Barranquilla campus' },
      isCutout: true,
    },
    about: {
      es: 'La sede que puedes recorrer en 3D: Software Factory, Be-Labs, tres salas y zona de descanso.',
      en: 'The campus you can walk through in 3D: Software Factory, Be-Labs, three classrooms and a lounge.',
    },
  },
  {
    id: 'medellin',
    city: 'Medellín',
    region: 'Antioquia',
    department: '05',
    coordinates: [-75.5636, 6.2518],
    zoom: 2.3,
    address: 'Calle 16 #55-129, piso 3',
    photo: {
      src: 'assets/riwi-cities/riwi-medellin.webp',
      width: 1400,
      height: 931,
      alt: { es: 'Recepción de la sede de Medellín', en: 'Reception of the Medellín campus' },
    },
    about: {
      es: 'Entras por la recepción, junto al espacio de coworking.',
      en: 'You come in through the reception, next to the coworking space.',
    },
  },
  {
    id: 'armenia',
    city: 'Armenia',
    region: 'Quindío',
    department: '63',
    coordinates: [-75.6811, 4.5339],
    zoom: 2.3,
    about: {
      es: 'Pronto publicaremos aquí su dirección.',
      en: 'We will publish its address here soon.',
    },
  },
  {
    id: 'san-andres',
    city: 'San Andrés',
    region: 'Archipiélago',
    department: '88',
    coordinates: [-81.7006, 12.5847],
    zoom: 7,
    about: {
      es: 'Pronto publicaremos aquí su dirección.',
      en: 'We will publish its address here soon.',
    },
  },
];

/** Search of the address on Google Maps, which offers the way from where the visitor is. */
export function directionsUrl({ city, address }: Campus): string {
  return `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(`RIWI ${address}, ${city}, Colombia`)}`;
}
