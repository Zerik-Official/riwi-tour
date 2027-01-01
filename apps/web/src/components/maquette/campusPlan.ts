import type { Locale } from '../../types/analytics';

/** What the model shows from above: closed, without the roof, or only the ground floor. */
export type MaquetteLevel = 'roof' | 'upper' | 'ground';

/** Floors of the campus that have rooms. */
export type CampusFloor = Exclude<MaquetteLevel, 'roof'>;

/**
 * Point of the floor plan in metres: `u` from the Calle 40 facade into the block and `v` from the Carrera 50 facade.
 * They are the same axes the model is built with.
 */
export interface PlanPoint {
  u: number;
  v: number;
  /** Height over the sidewalk; the floor of the level when missing. */
  height?: number;
}

/** Height of each floor over the sidewalk. */
export const FLOOR_HEIGHT: Record<CampusFloor, number> = { ground: 0.65, upper: 5.65 };

export interface CampusRoom {
  id: string;
  floor: CampusFloor;
  at: PlanPoint;
  /** Inside of the room, as `u0, u1, v0, v1`. */
  area: readonly [number, number, number, number];
  name: Record<Locale, string>;
  description: Record<Locale, string>;
}

/** Rooms of RIWI on both floors, named as on the plans of the campus. */
export const CAMPUS_ROOMS: readonly CampusRoom[] = [
  {
    id: 'software-factory',
    floor: 'ground',
    at: { u: 5.3, v: 5.2 },
    area: [0.45, 10.15, 0.45, 12.5],
    name: { es: 'Software Factory', en: 'Software Factory' },
    description: {
      es: 'La Sala 04 del plano: puestos con computador, pantalla y salida directa al patio.',
      en: 'Room 04 on the plan: computer desks, a screen and a direct way out to the courtyard.',
    },
  },
  {
    id: 'reception',
    floor: 'ground',
    at: { u: 3, v: 14.6 },
    area: [0.45, 10.15, 12.7, 16.7],
    name: { es: 'Recepción', en: 'Reception' },
    description: {
      es: 'La entrada por la Calle 40. Desde aquí sale la escalera al nivel 2.',
      en: 'The entrance on Calle 40. The stairs to level 2 start here.',
    },
  },
  {
    id: 'administration',
    floor: 'ground',
    at: { u: 3, v: 21 },
    area: [0.45, 10.15, 16.9, 24.7],
    name: { es: 'Administración', en: 'Administration' },
    description: {
      es: 'El equipo que acompaña tu proceso, con su sala de juntas.',
      en: 'The team that supports your process, with its meeting room.',
    },
  },
  {
    id: 'classroom-1',
    floor: 'upper',
    at: { u: 5.3, v: 24.6 },
    area: [0.45, 10.15, 20.1, 29],
    name: { es: 'Sala 1', en: 'Room 1' },
    description: {
      es: 'Aula con puestos dobles de computador, al final del ala de la Calle 40.',
      en: 'Classroom with double computer desks, at the end of the Calle 40 wing.',
    },
  },
  {
    id: 'classroom-2',
    floor: 'upper',
    at: { u: 5.3, v: 4.2 },
    area: [0.45, 10.15, 0.45, 8.5],
    name: { es: 'Sala 2', en: 'Room 2' },
    description: {
      es: 'Aula de la esquina, con ventanas a la Calle 40 y a la Carrera 50.',
      en: 'The corner classroom, with windows on Calle 40 and Carrera 50.',
    },
  },
  {
    id: 'classroom-3',
    floor: 'upper',
    at: { u: 18.7, v: 4 },
    area: [14.1, 23.4, 0.45, 7.5],
    name: { es: 'Sala 3', en: 'Room 3' },
    description: {
      es: 'Aula con dos puertas al pasillo del ala de la Carrera 50.',
      en: 'Classroom with two doors to the corridor of the Carrera 50 wing.',
    },
  },
  {
    id: 'lounge',
    floor: 'upper',
    at: { u: 2.6, v: 13.4 },
    area: [0.45, 10.15, 8.6, 16.8],
    name: { es: 'Zona de descanso', en: 'Lounge' },
    description: {
      es: 'Sofás y barra de café junto a la escalera, entre las salas 1 y 2.',
      en: 'Sofas and a coffee bar by the stairs, between rooms 1 and 2.',
    },
  },
  {
    id: 'be-labs',
    floor: 'upper',
    at: { u: 30, v: 4 },
    area: [23.6, 34.5, 0.45, 7.5],
    name: { es: 'Be-Labs', en: 'Be-Labs' },
    description: {
      es: 'El laboratorio de innovación, con sus salas de observación.',
      en: 'The innovation lab, with its observation rooms.',
    },
  },
];
