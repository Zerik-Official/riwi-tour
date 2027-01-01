import type { Locale } from '../../types/analytics';
import type { CampusFloor, PlanPoint } from './campusPlan';

export type SafetyKind = 'exit' | 'meeting' | 'extinguisher' | 'first-aid' | 'closed' | 'place';

export interface SafetyPoint {
  id: string;
  kind: SafetyKind;
  floor: CampusFloor;
  at: PlanPoint;
  label: Record<Locale, string>;
}

/** Signs of the evacuation plans of the campus, levels 1 and 2. */
export const SAFETY_POINTS: readonly SafetyPoint[] = [
  {
    id: 'exit-1',
    kind: 'exit',
    floor: 'ground',
    at: { u: 11.6, v: 9 },
    label: { es: 'Salida 1, acceso norte', en: 'Exit 1, north access' },
  },
  {
    id: 'exit-2',
    kind: 'exit',
    floor: 'ground',
    at: { u: -0.6, v: 14.6 },
    label: { es: 'Salida 2, acceso principal', en: 'Exit 2, main access' },
  },
  {
    id: 'meeting-point',
    kind: 'meeting',
    floor: 'ground',
    at: { u: -1.3, v: 31.5, height: 0.2 },
    label: { es: 'Punto de encuentro', en: 'Meeting point' },
  },
  {
    id: 'fabrica',
    kind: 'place',
    floor: 'ground',
    at: { u: 9, v: 31.5, height: 0.4 },
    label: { es: 'Fábrica de Cultura', en: 'Fábrica de Cultura' },
  },
  {
    id: 'closed-door',
    kind: 'closed',
    floor: 'ground',
    at: { u: 0, v: 3.1 },
    label: { es: 'Puerta clausurada, no es salida', en: 'Closed door, not an exit' },
  },
  {
    id: 'extinguisher-factory',
    kind: 'extinguisher',
    floor: 'ground',
    at: { u: 9.9, v: 10.3 },
    label: { es: 'Extintor', en: 'Fire extinguisher' },
  },
  {
    id: 'extinguisher-reception',
    kind: 'extinguisher',
    floor: 'ground',
    at: { u: 2.6, v: 16.4 },
    label: { es: 'Extintor', en: 'Fire extinguisher' },
  },
  {
    id: 'first-aid-ground',
    kind: 'first-aid',
    floor: 'ground',
    at: { u: 7.4, v: 13.1 },
    label: { es: 'Botiquín y camilla', en: 'First aid kit and stretcher' },
  },
  {
    id: 'stairs',
    kind: 'exit',
    floor: 'upper',
    at: { u: 7, v: 13.5 },
    label: { es: 'Salida 1, escalera oriental', en: 'Exit 1, east stairs' },
  },
  {
    id: 'extinguisher-corridor',
    kind: 'extinguisher',
    floor: 'upper',
    at: { u: 25.5, v: 9.6 },
    label: { es: 'Extintor', en: 'Fire extinguisher' },
  },
  {
    id: 'extinguisher-hall',
    kind: 'extinguisher',
    floor: 'upper',
    at: { u: 9.9, v: 10.6 },
    label: { es: 'Extintor', en: 'Fire extinguisher' },
  },
  {
    id: 'extinguisher-lounge',
    kind: 'extinguisher',
    floor: 'upper',
    at: { u: 5, v: 18.2 },
    label: { es: 'Extintor', en: 'Fire extinguisher' },
  },
  {
    id: 'first-aid-upper',
    kind: 'first-aid',
    floor: 'upper',
    at: { u: 10.9, v: 6.3 },
    label: { es: 'Botiquín', en: 'First aid kit' },
  },
];

/** From the main door along the sidewalk of Calle 40 to the entrance of the Fábrica de Cultura. */
const OUTSIDE_2: PlanPoint[] = [
  { u: 0.2, v: 14.6, height: 0.65 },
  { u: -1.3, v: 14.6, height: 0.2 },
  { u: -1.3, v: 31.5, height: 0.2 },
];
/** From the door of the Software Factory across the courtyard to the Fábrica de Cultura. */
const OUTSIDE_1: PlanPoint[] = [
  { u: 13.2, v: 9, height: 0.78 },
  { u: 15.6, v: 9, height: 0.45 },
  { u: 20.8, v: 12.6, height: 0.45 },
  { u: 20.8, v: 31.5, height: 0.45 },
  { u: 9, v: 31.5, height: 0.45 },
];

const UPPER_HALL: PlanPoint[] = [{ u: 4.95, v: 9.6 }, { u: 4.6, v: 13.45 }, { u: 6.1, v: 13.45 }];
const TO_EXIT_2: PlanPoint[] = [{ u: 3.5, v: 14.6 }, { u: 0.2, v: 14.6 }];

/** Arrows painted on each floor, as drawn on the plans. */
export const ROUTES: Record<CampusFloor, readonly (readonly PlanPoint[])[]> = {
  upper: [
    [{ u: 39.8, v: 8.75 }, { u: 10.4, v: 8.75 }, { u: 9.4, v: 9.6 }, ...UPPER_HALL],
    [{ u: 32.95, v: 5.9 }, { u: 32.95, v: 8.75 }],
    [{ u: 22.25, v: 5.9 }, { u: 22.25, v: 8.75 }],
    [{ u: 15.45, v: 5.9 }, { u: 15.45, v: 8.75 }],
    [{ u: 6.35, v: 1.2 }, { u: 6.35, v: 7.5 }, { u: 4.95, v: 7.5 }, { u: 4.95, v: 9.6 }],
    [{ u: 6.05, v: 27.6 }, { u: 6.05, v: 21 }, { u: 4.05, v: 21 }, { u: 4.05, v: 18 }, { u: 4.6, v: 13.45 }],
  ],
  ground: [
    [{ u: 4.95, v: 1.2 }, { u: 4.95, v: 12 }, { u: 3.5, v: 12 }, ...TO_EXIT_2],
    [{ u: 4.95, v: 9 }, { u: 13.2, v: 9 }],
    OUTSIDE_1,
    [{ u: 9.5, v: 19.7 }, { u: 9.5, v: 18.3 }, { u: 3.5, v: 18.3 }, { u: 3.5, v: 14.6 }],
    [{ u: 7.5, v: 20.2 }, { u: 7.5, v: 18.3 }],
    OUTSIDE_2,
  ],
};

/** Way down the stairs between both floors, with the height of every step of the turn. */
const STAIRS: PlanPoint[] = [
  { u: 6.1, v: 13.45, height: 5.65 },
  { u: 9, v: 13.45, height: 3.5 },
  { u: 9.5, v: 13.6, height: 3.5 },
  { u: 9.5, v: 16, height: 3.5 },
  { u: 8.9, v: 16.1, height: 3.5 },
  { u: 5.5, v: 16.1, height: 0.65 },
  { u: 4.4, v: 16.1, height: 0.65 },
];

const upperWay = (...points: PlanPoint[]): PlanPoint[] => [
  ...points.map((point) => ({ ...point, height: 5.65 })),
  ...STAIRS,
  { u: 3.5, v: 14.8 },
  ...OUTSIDE_2,
];
const corridorWay = (u: number, v: number): PlanPoint[] =>
  upperWay({ u, v }, { u, v: 8.75 }, { u: 10.4, v: 8.75 }, { u: 9.4, v: 9.6 }, { u: 4.95, v: 9.6 }, { u: 4.6, v: 13.45 });

export interface DrillGroup {
  /** Where its people walk, from their room to the outside. */
  path: readonly PlanPoint[];
  people: number;
}

/** Groups of the animated drill. They are an illustration, not the occupancy of the rooms. */
export const DRILL_GROUPS: readonly DrillGroup[] = [
  { people: 7, path: corridorWay(32.95, 5.2) },
  { people: 5, path: corridorWay(22.25, 5.2) },
  { people: 5, path: corridorWay(15.45, 5.2) },
  { people: 9, path: upperWay({ u: 6.35, v: 1.2 }, { u: 6.35, v: 7.5 }, { u: 4.95, v: 7.5 }, { u: 4.95, v: 9.6 }, { u: 4.6, v: 13.45 }) },
  { people: 9, path: upperWay({ u: 6.05, v: 27.6 }, { u: 6.05, v: 21 }, { u: 4.05, v: 21 }, { u: 4.05, v: 18 }, { u: 4.6, v: 13.45 }) },
  { people: 7, path: [{ u: 4.95, v: 1.2 }, { u: 4.95, v: 9 }, { u: 11.4, v: 9 }, ...OUTSIDE_1] },
  { people: 4, path: [{ u: 4.95, v: 10.4 }, { u: 4.95, v: 12 }, { u: 3.5, v: 12 }, { u: 3.5, v: 14.6 }, ...OUTSIDE_2] },
  { people: 5, path: [{ u: 9.5, v: 22.5 }, { u: 9.5, v: 18.3 }, { u: 3.5, v: 18.3 }, { u: 3.5, v: 14.6 }, ...OUTSIDE_2] },
];
